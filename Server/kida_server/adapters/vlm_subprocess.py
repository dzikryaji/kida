"""FastVLM subprocess adapter for Kida object understanding."""

from __future__ import annotations

import json
import re
import shlex
import subprocess
import tempfile
from pathlib import Path
from typing import Any, Callable

from kida_server.config import ServerConfiguration


Runner = Callable[..., subprocess.CompletedProcess[str]]


def extract_json_object(text: str) -> dict[str, Any]:
    stripped = text.strip()
    try:
        return json.loads(stripped)
    except json.JSONDecodeError:
        pass

    match = re.search(r"\{.*\}", stripped, flags=re.DOTALL)
    if not match:
        raise ValueError("FastVLM output did not contain a JSON object")
    return json.loads(match.group(0))


def build_prompt(detector: dict[str, Any]) -> str:
    alternatives = detector.get("alternatives") or []
    return f"""
You are Kida's careful visual identifier for a child's learning app.
Look at the single main object the child framed near the image center. Ignore background objects, people, app UI, screen controls, and virtual AR overlays.
Return ONLY one valid JSON object. No markdown, no comments, no thinking text.

Detector hint from the phone. Verify it visually, but use it when the image supports it:
- label: {detector.get("label", "object")}
- confidence: {detector.get("confidence", 0)}
- alternatives: {", ".join(alternatives) if alternatives else "none"}

Use exactly these keys: primaryLabel, characterName, confidence, visualSummary, childDescription, functionality, colors, material, shape, brand, readableText, likelyUses, safetyNotes, riskLevel, riskReason, uncertainty, personality, emotion, voiceGender, voiceFamily.

Rules:
- primaryLabel is one common lowercase noun for the target object.
- characterName is a fun, specific, kid-friendly name for this object character, 1-3 words in Title Case.
- confidence is a number from 0 to 1.
- visualSummary is one short factual sentence about visible color, shape, material, or visible parts.
- childDescription is one sentence a 5-year-old can understand: what the object is and what it looks like.
- functionality is one sentence a 5-year-old can understand: what this object helps people do.
- colors, readableText, likelyUses, and safetyNotes are arrays with at most 4 strings.
- riskLevel is exactly one of: none, contextual, high.
- riskReason is one short object-specific reason, or null when riskLevel="none".
- brand is a short brand name only when a logo or readable brand text is clearly visible; otherwise null.
- readableText is [] when no text is clearly readable.
- material and shape may be null when not visible.
- uncertainty is exactly one of: low, medium, high.
- personality is exactly one of: boss, cool, fancy, caregiver, cautious.
- emotion is exactly one of: happy, sad, angry.
- voiceGender is exactly one of: man, woman.
- voiceFamily is exactly one of: bright, gentle, confident, careful.
- Be the eyes only: describe what is visible. Do not explain general object knowledge beyond obvious safe everyday uses.
- Never identify people. Never guess brands, hidden text, or hidden parts.
- Choose personality by what the object is:
  boss = authority, money, control, status, or important household items; examples: cash, wallet, credit card, safe/piggy bank, remote control, keys, calculator, phone, laptop.
  cool = fun, sport, play, style, trend, activity, or entertainment; examples: ball, skateboard, sneakers, headphones, sunglasses, bicycle, controller, guitar.
  fancy = formal, elegant, decorative, special-occasion, or treated carefully because it is nice; examples: fancy glassware, watch, perfume bottle, framed photo, trophy, vase, fancy tableware.
  caregiver = comfort, softness, care, affection, or nurturing; examples: pillow, blanket, stuffed toy, plush, teapot, baby bottle, tissue box, flower.
  cautious = inherently hazardous objects that need grown-up handling; examples: knife, scissors, medicine bottle, chemical cleaner, lighter, exposed outlet, power saw, broken glass.
- Classify risk separately from personality:
  none = an ordinary object with no special concern in normal use.
  contextual = generally ordinary, but a particular use or state needs care; examples: fork, cable, battery, pan, pot, unlit candle, or ordinary hand tool.
  high = inherently hazardous, or a clearly visible active hazard; examples: knife, razor, medicine, chemical cleaner, lighter, broken glass, visible flame, boiling liquid, exposed sparking wire.
- A generic precaution or hypothetical possibility is not high risk. "A cup could hold a hot drink" is contextual at most; an ordinary cable or battery is contextual, not high.
- Only high risk forces personality="cautious", emotion="angry", voiceFamily="careful", with a grown-up safety note.
- For contextual risk, choose the object's normal personality and a friendly emotion. Add a brief safety note only when useful.
- Choose voiceGender and voiceFamily as a stable character identity. Do not output raw TTS provider voice IDs.
- Choose characterName from the object, color, shape, safe use, or personality. Avoid generic repeated names like "Sunny Bottle" or "Sip Scout". Do not use a different object word in the name, such as calling a fork a toaster. Do not copy the example name. Do not use a brand unless brand is visible.
- Make childDescription and functionality specific to the target object. Do not use web knowledge; use visible object identity and common everyday function.

Example format only, do not copy the values:
{{"primaryLabel":"book","characterName":"Page Pal","confidence":0.82,"visualSummary":"A small book with a light cover.","childDescription":"It looks like a little book with pages inside.","functionality":"It helps people read stories or information.","colors":["white"],"material":"paper","shape":"rectangle","brand":null,"readableText":[],"likelyUses":["reading"],"safetyNotes":[],"riskLevel":"none","riskReason":null,"uncertainty":"low","personality":"caregiver","emotion":"happy","voiceGender":"woman","voiceFamily":"gentle"}}

Now return the JSON for this image.
""".strip()


class FastVLMSubprocessAdapter:
    """Runs a configured local VLM command behind a small testable boundary."""

    def __init__(
        self,
        configuration: ServerConfiguration | None = None,
        runner: Runner = subprocess.run,
    ) -> None:
        self.configuration = configuration or ServerConfiguration.from_environment()
        self.runner = runner

    @property
    def is_configured(self) -> bool:
        return bool(self.configuration.fastvlm_command)

    def understand(
        self,
        image_bytes: bytes,
        detector: dict[str, Any],
        timeout: float | None = None,
    ) -> dict[str, Any] | None:
        raw_command = self.configuration.fastvlm_command
        if not raw_command:
            return None

        with tempfile.TemporaryDirectory(prefix="kida-fastvlm-") as temp_dir:
            temp_path = Path(temp_dir)
            image_path = temp_path / "object.jpg"
            prompt_path = temp_path / "prompt.txt"
            image_path.write_bytes(image_bytes)
            prompt_path.write_text(build_prompt(detector), encoding="utf-8")

            formatted = [
                part.format(image=str(image_path), prompt=str(prompt_path))
                for part in shlex.split(raw_command)
            ]
            if "{image}" not in raw_command:
                formatted.append(str(image_path))
            if "{prompt}" not in raw_command:
                formatted.extend(["--prompt", str(prompt_path)])

            completed = self.runner(
                formatted,
                capture_output=True,
                check=False,
                text=True,
                timeout=timeout or self.configuration.fastvlm_timeout,
            )
            if completed.returncode != 0:
                output = "\n".join(
                    part.strip()
                    for part in [completed.stdout, completed.stderr]
                    if part.strip()
                )
                raise RuntimeError(
                    f"VLM command exited {completed.returncode}: {output[:1200]}"
                )

        output = completed.stdout.strip()
        if not output:
            raise ValueError("FastVLM command returned empty output")
        parsed = extract_json_object(output)
        return parsed.get("objectIntelligence", parsed)
