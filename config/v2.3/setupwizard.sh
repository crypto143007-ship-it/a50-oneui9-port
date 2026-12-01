#!/bin/bash
# v2.3: Samsung setup wizard + Smart Switch back in the ROM (tester report #7).
# The wizard only runs if "Samsung setup wizard" is picked in the installer; otherwise
# first boot switches it off (see installer/options/ur_firstboot.sh).
bash "$(dirname "$0")/restore_apps.sh" priv-app/SecSetupWizard_Global priv-app/SmartSwitchAgent \
     priv-app/SmartSwitchAssistant app/SmartSwitchStub priv-app/SmartSwitchStub app/SmartSwitchAgent app/SmartSwitchAssistant 2>&1 | grep -v '^missing in dump'
