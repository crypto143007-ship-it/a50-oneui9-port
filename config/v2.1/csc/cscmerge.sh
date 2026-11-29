#!/bin/bash
# Step A: merge OWO + OXM CSC, add EUX fallback for other sales codes -> ~/csc_merged. Run: bash cscmerge.sh
set -e
M=~/csc_merged && rm -rf $M && mkdir -p $M
for p in optics prism; do cp -a ~/csc/$p $M/; cp -a ~/csc_oxm/$p/. $M/$p/; done
# common A50 / Samsung sales codes not in OWO/OXM -> EUX (English, follows the SIM)
CODES="XAC BMC BWA FMC GLW KDO MTA RWC SPR TLS VMC VTR ESK XAA ATT TMB VZW USC AIO XAS CCT
BTU EVR O2U VOD XEU H3G DBT DTM VD2 EPL XEF SFR FTM BOG ITV TIM OMN WIN XEO XEH ROM CNX SEB TEB
TPH XEZ ATO MAX DRE NEE TEL TDC SEE TNZ VDS PHE ATL AMN SWC MOZ ORX AUT DCO TOP TRG MOB SIO
VIP XFE XFM XFC LUX PRO NOR TMZ IDE TNL VDH SEK SER ECT KOO SKC KTC LUC CHC CHN TGY XXV DKR
TPA TTT CHE CHO GTO ARO UFN COO ZTO ZTA ZTM PSN NZC XNZ TEL OPS VAU OPP SFG TCL XSG XSE ZVV"
n=0
for d in optics/configs/carriers/single prism/etc/carriers/single prism/media/carriers/single; do
  [ -d $M/$d/EUX ] || continue
  for c in $CODES; do [ -e $M/$d/$c ] || { ln -s EUX $M/$d/$c; n=$((n+1)); }; done
done
echo "real carriers: $(ls -d $M/optics/configs/carriers/single/*/ | wc -l) | EUX fallback links: $n"
du -sh $M/optics $M/prism $M/prism/* 2>/dev/null | sort -h | tail -6
