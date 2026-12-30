import unittest

from check_android_apk import problems

PKG = "com.tashil.gift.dev"
PERMS = f"""package: {PKG}
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.CAMERA'
permission: {PKG}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
uses-permission: name='{PKG}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
"""
NS = "http://schemas.android.com/apk/res/android"
MANIFEST = f"""      A: {NS}:usesCleartextTraffic(0x010104ec)=false
      A: {NS}:networkSecurityConfig(0x01010527)=@0x7f0f0001
"""
NETWORK = 'E: base-config\n  A: cleartextTrafficPermitted="false" (Raw: "false")\n'


class CheckAndroidApk(unittest.TestCase):
    def bad(self, perms=PERMS, manifest=MANIFEST, network=NETWORK):
        return problems(perms, manifest, network, PKG)[0]

    def test_the_expected_app_passes(self):
        self.assertEqual(self.bad(), [])

    def test_a_permission_a_plugin_added(self):
        extra = PERMS + "uses-permission: name='android.permission.RECORD_AUDIO'\n"
        self.assertEqual(self.bad(perms=extra), ["permission not allowed: android.permission.RECORD_AUDIO"])

    def test_http_allowed_in_either_place(self):
        self.assertEqual(len(self.bad(manifest=MANIFEST.replace("=false", "=true"))), 1)
        self.assertEqual(len(self.bad(network=NETWORK.replace("false", "true"))), 1)

    def test_no_network_config(self):
        self.assertEqual(self.bad(manifest=MANIFEST.split("\n")[0]), ["android:networkSecurityConfig is missing"])

    def test_the_other_flavor(self):
        self.assertIn("package is com.tashil.gift, not " + PKG,
                      self.bad(perms=PERMS.replace(f"package: {PKG}", "package: com.tashil.gift")))

    def test_an_empty_dump_never_passes(self):
        self.assertTrue(self.bad(perms=""))


if __name__ == "__main__":
    unittest.main()
