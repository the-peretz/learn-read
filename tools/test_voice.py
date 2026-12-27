"""Lightweight signal regression cases, run with .local-reading/bin/python tools/test_voice.py."""
import unittest
from worker import has_voice, clip_letter, quality
import numpy as np


class VoiceGateTests(unittest.TestCase):
    def test_signal_diagnostics(self):
        tone = np.sin(2*np.pi*250*np.arange(16000)/16000)
        rng = np.random.default_rng(7)
        cases = [
            ("silence",np.zeros(16000)), ("silence",np.ones(16000)*.05),
            ("quiet",.002*tone), ("short",.08*tone[:960]),
            ("clipped",np.clip(1.5*tone,-1,.9999)),
            ("invalid",np.full(1600,np.nan)),
            ("noise",rng.normal(0,.04,16000)),
            ("noise",np.tile(.02*tone,3)),
            ("ok",.04*tone[:1600]), ("ok",np.r_[.04*tone[:3200],np.zeros(16000)])]
        for expected,wave in cases:
            with self.subTest(expected=expected):
                self.assertEqual(quality(wave),expected)
                self.assertEqual(has_voice(wave),expected == "ok")

    def test_trim_reestimates_background(self):
        rng = np.random.default_rng(23)
        for rms in (.0002,.004,.007):
            wave = rng.normal(0,rms,40000)
            wave[16000:22400] += .15*np.sin(np.arange(6400)*.08)
            trimmed = clip_letter(wave)
            np.testing.assert_array_equal(trimmed, wave[16000-1920:22400+2560])

    def test_rejects_silence_clicks_and_broadband_noise(self):
        rng = np.random.default_rng(42)
        for audio in [np.zeros(16000), np.array([]), np.ones(16000)*.01,
                      np.r_[np.ones(80), np.zeros(8000)],
                      rng.normal(0,.027,16000), rng.normal(0,.25,16000)]:
            self.assertFalse(has_voice(audio))

    def test_letter_trims_only_external_silence(self):
        syllable = .05*np.sin(np.arange(3200)*.1)
        word = np.r_[syllable,np.zeros(3200),syllable]
        trimmed = clip_letter(np.r_[np.zeros(32000),word,np.zeros(16000)])
        np.testing.assert_array_equal(trimmed, np.r_[np.zeros(1920),word,np.zeros(2560)])

    def test_preserves_short_vowel_with_long_pauses_and_background(self):
        t = np.arange(3200)/16000
        signal = .05*np.sin(2*np.pi*290*t)+.03*np.sin(2*np.pi*870*t)
        speech = np.r_[np.zeros(8000),signal,np.zeros(16000)]
        self.assertTrue(has_voice(speech))
        self.assertTrue(has_voice(speech + np.random.default_rng(12).normal(0,.01,len(speech))))


if __name__ == '__main__':
    unittest.main()
