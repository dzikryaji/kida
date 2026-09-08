"""Local JSON-backed object-fact adapter."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Iterable

from kida_server.domain.policy import normalize_label


class LocalFactStore:
    def __init__(
        self,
        *,
        entries: Iterable[dict[str, Any]] | None = None,
        facts_path: Path | None = None,
    ) -> None:
        if entries is not None:
            self.entries = list(entries)
            return
        path = facts_path or Path(__file__).resolve().parents[2] / "object_facts.json"
        with path.open("r", encoding="utf-8") as handle:
            self.entries = json.load(handle)

    def retrieve(self, label_candidates: list[str], limit: int = 6) -> dict[str, Any]:
        ranked = sorted(
            ((self._score(entry, label_candidates), entry) for entry in self.entries),
            key=lambda item: item[0],
            reverse=True,
        )
        selected = next((entry for score, entry in ranked if score > 0), None)
        if selected is None:
            label = normalize_label(label_candidates[0] if label_candidates else "object")
            return {
                "label": label,
                "facts": [
                    "Every object has a shape, a material, and a job.",
                    "Looking closely can reveal color, texture, parts, and clues.",
                ],
                "safetyNotes": [
                    "Avoid telling a child to taste, open, climb, or use unknown objects without an adult."
                ],
                "suggestedQuestions": [
                    "What are you?",
                    "What are you made of?",
                    "What do you do?",
                ],
            }
        return {
            "label": selected["label"],
            "facts": selected.get("facts", [])[:limit],
            "safetyNotes": selected.get("safetyNotes", []),
            "suggestedQuestions": selected.get("suggestedQuestions", [])[:4],
        }

    @staticmethod
    def _score(entry: dict[str, Any], label_candidates: list[str]) -> int:
        terms = {normalize_label(entry.get("label", ""))}
        terms.update(normalize_label(alias) for alias in entry.get("aliases", []))
        score = 0
        for candidate in label_candidates:
            normalized = normalize_label(candidate)
            if normalized in terms or any(
                normalized in term or term in normalized for term in terms
            ):
                score += 4
        return score
