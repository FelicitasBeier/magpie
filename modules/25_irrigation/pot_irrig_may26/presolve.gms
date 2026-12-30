*** |  (C) 2008-2025 Potsdam Institute for Climate Impact Research (PIK)
*** |  authors, and contributors see CITATION.cff file. This file is part
*** |  of MAgPIE and licensed under AGPL-3.0-or-later. Under Section 7 of
*** |  AGPL-3.0, you are granted additional permissions described in the
*** |  MAgPIE License Exception, version 1.0 (see LICENSE file).
*** |  Contact: magpie@pik-potsdam.de

*' Initialization of areas equipped for irrigation
p25_AEI_start(t,j) = pc25_AEI_start(j);

* Agricultural water demand
ic25_wat_req_k(j,k) = i25_wat_req_k(t,j,k);

* Volumetric water pricing in the current time step (all regions).
ic25_water_price(i) = 0;
if (m_year(t) >= s25_water_price_startyear,
  ic25_water_price(i) = s25_water_price;
);

* Non-agricultural water use and environmental flow requirements are accounted for in mrwater
* (already subtracted from the water available for agriculture) and do not enter module 25 constraints.
* Non-agricultural totals are reported via i25_wat_nonag; no sector split yet.
*** To Do: sector split of non-agricultural water use for reporting (sector shares from mrwater)
vm_watdem.fx(watdem_exo25,j) = 0;

*' Potentially irrigated areas and renewable water are interpolated between the current-cropland (curr)
*' and the potential-cropland (pot) variant. The weight of the pot variant is the cropland expansion of the
*' previous time step (cropped area, as in the mrwater current-cropland definition) relative to the
*' potential expansion until the land available for irrigation is fully used (`c25_pia_land`).
if (ord(t) = 1,
  p25_cropped_start(j) = sum((w,kcr), pcm_area(j,w,kcr));
);
$ifthen "%c25_pia_land%" == "interpolate"
p25_land_weight(t,j) = 0;
p25_land_weight(t,j)$(i25_avl_land_irrig(t,j) > p25_cropped_start(j))
  = min(1, max(0, (sum((w,kcr), pcm_area(j,w,kcr)) - p25_cropped_start(j))
                  / (i25_avl_land_irrig(t,j) - p25_cropped_start(j))));
$elseif "%c25_pia_land%" == "pot"
p25_land_weight(t,j) = 1;
$else
p25_land_weight(t,j) = 0;
$endif
p25_PIA(t,j) = i25_pia(t,j,"curr") + p25_land_weight(t,j) * (i25_pia(t,j,"pot") - i25_pia(t,j,"curr"));
p25_wat_avail(t,j,"renewable") = i25_wat_avail_ren(t,j,"curr")
                                 + p25_land_weight(t,j) * (i25_wat_avail_ren(t,j,"pot") - i25_wat_avail_ren(t,j,"curr"));

v25_watavail.fx(j,"renewable") = p25_wat_avail(t,j,"renewable");
v25_watavail.fx(j,"non_renewable") = p25_wat_avail(t,j,"non_renewable");

*' No AEI expansion before `s25_AEI_expansion_start` (default: not in the initialization year,
*' so that irrigated areas stay within the initial AEI)
v25_AEI_expansion.lo(j) = 0;
v25_AEI_expansion.up(j) = Inf;
if (m_year(t) < s25_AEI_expansion_start,
  v25_AEI_expansion.fx(j) = 0;
);
