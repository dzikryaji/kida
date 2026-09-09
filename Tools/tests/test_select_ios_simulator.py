from __future__ import annotations

import unittest

from Tools.select_ios_simulator import select_simulator


class SelectSimulatorTests(unittest.TestCase):
    def test_selects_newest_available_iphone_meeting_minimum_ios(self) -> None:
        devices = {
            "devices": {
                "com.apple.CoreSimulator.SimRuntime.iOS-26-4": [
                    {"name": "iPhone 16", "udid": "too-old", "isAvailable": True}
                ],
                "com.apple.CoreSimulator.SimRuntime.iOS-26-5": [
                    {"name": "iPhone 17", "udid": "older", "isAvailable": True}
                ],
                "com.apple.CoreSimulator.SimRuntime.iOS-26-6": [
                    {"name": "iPad Pro", "udid": "ipad", "isAvailable": True},
                    {"name": "iPhone 17 Pro", "udid": "newest", "isAvailable": True},
                ],
            }
        }

        self.assertEqual(select_simulator(devices, minimum_version=(26, 5)), "newest")

    def test_ignores_unavailable_devices(self) -> None:
        devices = {
            "devices": {
                "com.apple.CoreSimulator.SimRuntime.iOS-26-6": [
                    {"name": "iPhone 17 Pro", "udid": "offline", "isAvailable": False}
                ]
            }
        }

        self.assertIsNone(select_simulator(devices, minimum_version=(26, 5)))

    def test_returns_none_when_only_older_runtime_exists(self) -> None:
        devices = {
            "devices": {
                "com.apple.CoreSimulator.SimRuntime.iOS-18-6": [
                    {"name": "iPhone 16", "udid": "old", "isAvailable": True}
                ]
            }
        }

        self.assertIsNone(select_simulator(devices, minimum_version=(26, 5)))


if __name__ == "__main__":
    unittest.main()
