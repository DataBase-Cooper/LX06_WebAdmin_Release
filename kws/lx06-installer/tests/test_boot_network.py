
from pathlib import Path
import importlib.util
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("patch_boot_network",ROOT/"scripts/patch_boot_network.py")
patch=importlib.util.module_from_spec(spec)
spec.loader.exec_module(patch)


class BootNetwork(unittest.TestCase):
    def test_removes_old_and_background_boot_timers_without_changing_adjacent_lines(self):
        original=b"#!/bin/sh\nboot() {\n    boot_prepare\n"
        suffix=b"    boot_ready\n}\n"
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/"boot"
            for hook in (patch.BOOT_DELAY_OLD,patch.BOOT_DELAY_BACKGROUND):
                path.write_bytes(original+b"    "+hook+b"\n"+suffix)
                patch.patch_boot(path)
                patch.patch_boot(path)
                self.assertEqual(path.read_bytes(),original+suffix)

    def test_lease_is_reported_before_dns_restart_and_keeps_bound_hooks(self):
        dhcp=b'''case "$1" in
    renew)
        miio_wireless_connected_event "renew"
    ;;
    bound)
        sh /usr/lib/lx06/ssh-lan.sh
        sh /usr/lib/lx06/ssh-diag.sh dhcp_bound &
        setup_interface
        /etc/init.d/dnsmasq  restart 1>/dev/null 2>&1
        echo "$ip" > /tmp/dhcp_done_flag
        fsync /tmp/dhcp_done_flag
        miio_wireless_connected_event "bound"
        restart_audio
    ;;
esac
'''
        with tempfile.TemporaryDirectory() as tmp:
            path=Path(tmp)/"simple_dhcp.sh"
            path.write_bytes(dhcp)
            patch.patch_dhcp(path)
            patched=path.read_bytes()
            patch.patch_dhcp(path)
            self.assertEqual(path.read_bytes(),patched)
            self.assertIn(b"sh /usr/lib/lx06/ssh-lan.sh",patched)
            self.assertIn(b"sh /usr/lib/lx06/ssh-diag.sh dhcp_bound",patched)
            self.assertEqual(patched.count(patch.DNS_RESTART),1)
            self.assertLess(patched.index(b"fsync /tmp/dhcp_done_flag"),patched.index(patch.BOUND_READY))
            self.assertLess(patched.index(patch.BOUND_READY),patched.index(patch.DNS_RESTART))
            self.assertLess(patched.index(patch.DNS_RESTART),patched.index(b"restart_audio"))
