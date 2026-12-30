*** |  (C) 2008-2025 Potsdam Institute for Climate Impact Research (PIK)
*** |  authors, and contributors see CITATION.cff file. This file is part
*** |  of MAgPIE and licensed under AGPL-3.0-or-later. Under Section 7 of
*** |  AGPL-3.0, you are granted additional permissions described in the
*** |  MAgPIE License Exception, version 1.0 (see LICENSE file).
*** |  Contact: magpie@pik-potsdam.de

* The harmonization year of the mrwater inputs (all water scenarios follow ssp2 until then) must agree with sm_fix_SSP2
abort$(sm_fix_SSP2 <> f25_harmonization("harmonization_year")) "Module 25: sm_fix_SSP2 differs from the harmonization year of the mrwater inputs";
* nocc_hist: climate in the mrwater inputs is held constant from the harmonization year on, which must agree with sm_fix_cc
$if "%c25_climate_scenario%" == "nocc_hist" abort$(sm_fix_cc <> f25_harmonization("harmonization_year")) "Module 25: sm_fix_cc differs from the harmonization year of the mrwater inputs (climate freeze year of nocc_hist)";

*' Area equipped for irrigation in initialization year
pc25_AEI_start(j) = f25_irrig("y1995",j);

*' Potentially irrigated areas, renewable water and potential land of the selected scenario.
*' PIA and water are given for two land variants: current cropland (curr) and potential cropland (pot).
*' They are interpolated in presolve according to the cropland expansion (`c25_pia_land`).
i25_pia(t_all,j,land25) = f25_pia(t_all,j,"%c25_water_scenario%","%c25_climate_scenario%",land25);
i25_wat_avail_ren(t,j,land25) = f25_wat_avail(t,j,"%c25_water_scenario%","%c25_climate_scenario%",land25,"withdrawal");
i25_avl_land_irrig(t_all,j) = f25_avl_land_irrig(t_all,j,"%c25_water_scenario%");

*' Share of AEI that depreciates within a time step (geometric depreciation over the time step length).
*' No depreciation in the initialization time step, so that AEI reproduces the initial irrigated areas,
*' and no depreciation before `s25_AEI_depreciation_start`.
i25_AEI_depr_share(t) = (1 - (1 - s25_AEI_depreciation)**m_yeardiff(t))$(ord(t) > 1 and m_year(t) >= s25_AEI_depreciation_start);

*' Global unit costs for irrigation expansion and maintenance:
*' mean of the regional unit costs of the initialization year weighted by initial AEI,
*' or a global expansion unit cost set by the user (`c25_AEI_unitcost_glo`)
i25_unitcost_AEI_glo(invtype25) = sum(i, f25_cost_irrig("y1995",i,invtype25) * sum(cell(i,j), pc25_AEI_start(j)))
                                  / sum(j, pc25_AEI_start(j));
$ifthen not "%c25_AEI_unitcost_glo%" == "weighted"
i25_unitcost_AEI_glo("maintenance") = %c25_AEI_unitcost_glo% * i25_unitcost_AEI_glo("maintenance") / i25_unitcost_AEI_glo("expansion");
i25_unitcost_AEI_glo("expansion") = %c25_AEI_unitcost_glo%;
$endif

*' Unit costs for irrigation expansion and maintenance: regional unit costs of the initialization year,
*' global unit cost, or linear convergence from regional to global unit costs (`c25_AEI_unitcost`)
$ifthen "%c25_AEI_unitcost%" == "global"
i25_unitcost_conv_share(t_all) = 1;
$elseif "%c25_AEI_unitcost%" == "converge"
m_linear_time_interpol(i25_unitcost_conv_share,s25_AEI_unitcost_conv_start,s25_AEI_unitcost_conv_end,0,1);
$else
i25_unitcost_conv_share(t_all) = 0;
$endif
i25_unitcost_AEI(t_all,i,invtype25) = (1 - i25_unitcost_conv_share(t_all)) * f25_cost_irrig("y1995",i,invtype25)
                                      + i25_unitcost_conv_share(t_all) * i25_unitcost_AEI_glo(invtype25);
*To Do: scenario-dependent unit cost settings (e.g. SSP2 converge; SSP3, SSP4 regional)

i25_wat_req_k(t,j,kve) = f25_wat_req_kve(t,j,kve);
i25_wat_req_k(t,j,kli) = f25_wat_req_kli(kli);

*' Freshwater sources available for agricultural usage are provided 
*' by mrwater preprocessing.
*' It includes renewable resources (river discharge from precipitation,
*' including surface water flows and shallow / renewable groundwater)
*' and non-renewable water resources (e.g., fossil groundwater) that are
*' derived from historical water withdrawals beyond locally available
*' renewable freshwater resources (until the harmonization year, constant afterwards).
*' The non-renewable groundwater pool is available in all scenarios.
*' Water reserved for non-agricultural purposes (exogenous to MAgPIE)
*' are already subtracted, such that these freshwater sources are those 
*' available for agricultural usage.
*' Desalination is not accounted for.
p25_wat_avail(t,j,"non_renewable") = f25_nonren_gw(t,j,"nonren_ag");

*' Non-agricultural water use of the selected scenario (reporting only)
i25_wat_nonag(t,j,nonag25,wtype25) = f25_wat_nonag(t,j,"%c25_water_scenario%","%c25_climate_scenario%",nonag25,wtype25);

* The input files must contain data for the selected water and climate scenario
abort$(sum((t,j,land25), i25_pia(t,j,land25)) = 0) "Module 25: f25_pia contains no data for the selected c25_water_scenario and c25_climate_scenario. Check the input files.";
abort$(sum((t,j,land25), i25_wat_avail_ren(t,j,land25)) = 0) "Module 25: f25_wat_avail contains no data for the selected c25_water_scenario and c25_climate_scenario. Check the input files.";
abort$(sum((t,j), i25_avl_land_irrig(t,j)) = 0) "Module 25: f25_avl_land_irrig contains no data for the selected c25_water_scenario. Check the input files.";
