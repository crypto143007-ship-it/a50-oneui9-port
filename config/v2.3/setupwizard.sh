#!/bin/bash
# v2.3: Samsung setup wizard + Smart Switch back in the ROM (tester report #7).
# The wizard only runs if "Samsung setup wizard" is picked in the installer; otherwise
# first boot switches it off (see installer/options/ur_firstboot.sh).
bash "$(dirname "$0")/restore_apps.sh" priv-app/SecSetupWizard_Global priv-app/SmartSwitchAgent \
     priv-app/SmartSwitchAssistant app/SmartSwitchStub priv-app/SmartSwitchStub app/SmartSwitchAgent app/SmartSwitchAssistant 2>&1 | grep -v '^missing in dump'
# Google's half of setup (language, Wi-Fi, account, terms) + restore from old phone.
# Without these, Samsung's wizard shows only the theme page and finishes.
D=~/SuperRs-Kitchen_Linux-64_v3.2.2.2/superr_android17; T=~/s26fe/sys17/system/system
SRC=$D/system_ext S=$T/system_ext PFX=system_ext/ bash "$(dirname "$0")/restore_apps.sh" priv-app/SetupWizard
# product apps live in the main system folder on this ROM
SRC=$D/product    S=$T            bash "$(dirname "$0")/restore_apps.sh" priv-app/GoogleRestore
