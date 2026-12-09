"""Hermetic container checks; no personal data or external service credentials."""
import argparse
import io
import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

api = runpy.run_path("/usr/local/bin/hermes-osint")


def call(action, **kwargs):
    return api["run"](argparse.Namespace(action=action, **kwargs))


class Integrations(unittest.TestCase):
    def test_offline_inputs(self):
        with patch("sys.stdin", io.StringIO("081234567890\n")):
            self.assertEqual(call("phone")["e164"], "+6281234567890")
        for value, expected in [("0" * 16, True), ("1" * 15, False), ("９" * 16, False)]:
            with patch("sys.stdin", io.StringIO(value)):
                self.assertEqual(call("nik-format"), {"format_16_digit_ascii": expected,
                                                       "identity_verified": False})

    def test_photo_without_gps(self):
        with tempfile.TemporaryDirectory() as directory:
            photo = Path(directory) / "picture.ppm"
            photo.write_bytes(b"P6\n1 1\n255\n\x00\x00\x00")
            self.assertEqual(call("photo", file=photo), {})

    def test_news(self):
        with patch("requests.get") as get:
            response = get.return_value
            response.status_code = 200
            response.headers = {"content-type": "application/json"}
            response.content = b'{"articles":[{"title":"Fixture","url":"https://example.org","sourcecountry":"Indonesia"}]}'
            self.assertEqual(call("news", query="fasilitas publik")[0]["title"], "Fixture")

    @patch.dict(os.environ, {"OPENREFINE_URL": "https://refine.example", "OPENREFINE_PROJECT": "123"})
    def test_refine(self):
        with patch("requests.get") as get:
            response = get.return_value
            response.status_code = 200
            response.json.side_effect = [
                {"columnModel": {"columns": [{"name": "org", "cellIndex": 1}]}},
                {"rows": [{"cells": [None, {"v": "Example"}]}]}]
            self.assertEqual(call("refine")["rows"], [{"org": "Example"}])

    @patch.dict(os.environ, {"OWNTRACKS_URL": "https://tracker.example",
                             "OWNTRACKS_USER": "owner", "OWNTRACKS_DEVICE": "demo"})
    def test_device_scope(self):
        with patch("requests.get") as get:
            response = get.return_value
            response.status_code = 200
            record = dict(username="owner", device="demo", lat=0, lon=0, tst=0)
            response.json.return_value = [dict(record, device="other")]
            with self.assertRaises(ValueError):
                call("own-device")
            response.json.return_value = [record]
            self.assertEqual(call("own-device")["reported_at"], "1970-01-01T00:00:00+00:00")

    def test_osm_protocol(self):
        executable = ["/opt/osint/node", "/opt/osint/npm/node_modules/osm-mcp/dist/index.js"]
        with subprocess.Popen(executable, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                              text=True, env={**os.environ, "OSM_ALLOW_TOOLS": "essential"}) as proc:
            try:
                def send(message):
                    proc.stdin.write(json.dumps(dict(jsonrpc="2.0", **message)) + "\n")
                    proc.stdin.flush()
                send(dict(id=1, method="initialize", params={
                    "protocolVersion": "2025-03-26", "capabilities": {},
                    "clientInfo": {"name": "hermes-ci", "version": "1"}}))
                self.assertIn("serverInfo", json.loads(proc.stdout.readline())["result"])
                send(dict(method="notifications/initialized"))
                send(dict(id=2, method="tools/list", params={}))
                tools = json.loads(proc.stdout.readline())["result"]["tools"]
                self.assertTrue({"geocode", "reverse_geocode"} <= {t["name"] for t in tools})
            finally:
                proc.terminate()


if __name__ == "__main__":
    unittest.main()
