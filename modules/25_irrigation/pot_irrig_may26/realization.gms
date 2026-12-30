*** |  (C) 2008-2025 Potsdam Institute for Climate Impact Research (PIK)
*** |  authors, and contributors see CITATION.cff file. This file is part
*** |  of MAgPIE and licensed under AGPL-3.0-or-later. Under Section 7 of
*** |  AGPL-3.0, you are granted additional permissions described in the
*** |  MAgPIE License Exception, version 1.0 (see LICENSE file).
*** |  Contact: magpie@pik-potsdam.de

*' @description This realization models irrigation expansion endogenously, 
*' considering local irrigation water availability constraints as determined 
*' in the water flow accumulation algorithm mrwater using LPJmL data (@beier_technical_2023)
*' and calculates irrigation water demand.
*'
*' *Irrigated Areas:*
*' Irrigation expansion is determined endogenously, 
*' i.e. by expanding area equipped for irrigation (AEI).
*' Initial values for AEI are areas that are irrigated in the initial time step according to LandInG [@ostberg_landing_2023].
*' AEI depreciates at an annual rate set via `s25_AEI_depreciation` from the year `s25_AEI_depreciation_start` on
*' (never in the initialization time step). By default, AEI does not depreciate in the historical period
*' (before 2025), as the observed AEI is a net stock that already includes past rehabilitation.
*' Depreciated AEI is lost unless it is maintained (rehabilitated) at the maintenance unit cost.
*' AEI can be expanded from the year `s25_AEI_expansion_start` on. By default, AEI is not expanded in the
*' initialization year, so that irrigated areas stay within the initial AEI.
*' Irrigated crop production can only take place where irrigation infrastructure is present
*' and where irrigation is possible based on local water availability following the rule of 
*' the hydro-economic algorithm mrwater using LPJmL data (@beier_technical_2023).
*'
*' Following [@palazzo_investment_2019], unit cost for irrigation differ for new infrastructure development
*' and rehabilitation of existing irrigated area based on data by [@inocencio_lessons_2005] and [inocencio_costs_2007].
*' Given that [inocencio_costs_2007] find that irrigation in Sub-Saharan Africa is not inherently more expensive 
*' than comparable projects in other developing regions and high average costs are driven by failed projects, 
*' only successful projects are considered for regional unit costs to avoid systematic biases.
*'
*' The unit costs are either the regional unit costs of the initialization year (default),
*' one global unit cost for all regions, or a linear convergence from the regional to the global unit cost
*' (`c25_AEI_unitcost`). The global unit cost is the mean of the regional unit costs weighted by initial AEI
*' or a global expansion unit cost set by the user (`c25_AEI_unitcost_glo`).
*'
*' *Water demand*:
*' Water withdrawals for the agricultural sector are modeled endogenously
*' based on irrigated cropland `vm_area(j,kcr,"irrigated")` 
*' and livestock production `vm_prod(j,kli)`.
*' Non-agricultural water use (manufacturing, electricity, domestic) and environmental flow
*' protection (EFP) are accounted for in the mrwater river routing and are part of
*' the water scenarios from mrwater, which are selected via `c25_water_scenario`.
*' Water reserved for these uses is not available for agriculture.
*' Non-agricultural demand, demand served from renewable sources and unmet demand
*' are passed through for reporting (totals, no sector split yet).
*' Optionally, a volumetric price on agricultural water withdrawals can be set
*' (`s25_water_price`, from `s25_water_price_startyear` on), e.g. to represent recurring costs of irrigation
*' such as pumping energy and water charges. Literature values range from about 0.006 to 0.05 USD17MER per m^3
*' [@singh_assessing_2023; @cornish_water_2004; @vandenberg_cost_2016]. They mix cost types
*' (energy only, purchased water, total irrigation service cost) and are suited for sensitivity tests.
*' Subsidies on energy for irrigation are not represented.
*** To Do: Fade-in of scenarios in GAMS (share of ssp2 and selected scenario) and documentation (stage 2)
*'
*' *Water availability for irrigation*:
*' Water availability for irrigation is based on potential irrigation water withdrawals 
*' determined in the water flow accumulation algorithm mrwater [@beier_technical_2023] 
*' based on annual runoff from a natural vegetation run from LPJmL [@vonBloh_implementing_2018].
*' It includes renewable freshwater resources, i.e. runoff generated from precipitation 
*' and snowfall. Assuming a long-term water balance, all runoff is assumed to enter rivers, 
*' neglecting temporal groundwater recharge dynamics. 
*' Historical water withdrawals beyond locally available renewable freshwater resources
*' are accounted for as non-renewable groundwater [@beier_irrigation_2026]
*' (until the harmonization year, constant afterwards).
*' The non-renewable groundwater pool for agriculture is available in all water scenarios.
*' Potentially irrigated areas include areas irrigated with non-renewable groundwater.
*'
*' Potentially irrigated areas and renewable water for agriculture are provided by mrwater for two
*' land variants: irrigation only on current cropland of the initialization year (curr) and on all
*' potential cropland (pot). With `c25_pia_land = interpolate` (default), both are interpolated
*' linearly between the two variants. The weight of the pot variant is the cropland expansion of the
*' previous time step (cropped area) relative to the expansion until all land available
*' for irrigation in mrwater is used. Without cropland expansion, the curr variant applies.
*'
*' The climate scenario of all mrwater inputs is selected via `c25_climate_scenario`.

*' @limitations Water usage and efficiency are calculated in the preprocessing (mrwater)
*' to ensure spatial cell water balance consistency.
*' Therefore, settings are prescribed and cannot be flexibly adjusted during MAgPIE runtime.
*' Potentially irrigated areas and water availability are fixed per water scenario and land variant and do not
*' react to irrigation decisions in MAgPIE (e.g. upstream-downstream competition is resolved in mrwater).
*' They react to cropland expansion only through the linear interpolation between the land variants:
*' each new hectare of cropland gets the average additional irrigation potential per hectare of the
*' not-yet-used suitable land, (PIA of pot - PIA of curr) / (land available for irrigation - initial cropped area),
*' independent of where the cropland expands within the cluster.
*' As the land available for irrigation (land suitable under irrigated conditions) is large compared with the
*' cropped area (globally about 5.6 times in 1995), the interpolation weight stays small and the potentially
*' irrigated areas and water stay close to the current-cropland variant.
*' Non-agricultural water use and environmental flows are exogenous; water for them is reserved in mrwater.
*' Livestock water demand is not part of the mrwater river routing. In MAgPIE, it draws on the water
*' available for irrigation, so less water is left for irrigation than assumed for the potentially
*' irrigated areas in mrwater.
*' Water and potentially irrigated areas are aggregated to clusters. Within a cluster, water is
*' treated as one pool: water of one grid cell can serve irrigated area in any other grid cell of
*' the cluster, also beyond the transport distance assumed in mrwater. The grid cell water limit
*' is kept only through the potentially irrigated areas (`q25_pia`).
*' Desalination is not accounted for.

*####################### R SECTION START (PHASES) ##############################
$Ifi "%phase%" == "sets" $include "./modules/25_irrigation/pot_irrig_may26/sets.gms"
$Ifi "%phase%" == "declarations" $include "./modules/25_irrigation/pot_irrig_may26/declarations.gms"
$Ifi "%phase%" == "input" $include "./modules/25_irrigation/pot_irrig_may26/input.gms"
$Ifi "%phase%" == "equations" $include "./modules/25_irrigation/pot_irrig_may26/equations.gms"
$Ifi "%phase%" == "scaling" $include "./modules/25_irrigation/pot_irrig_may26/scaling.gms"
$Ifi "%phase%" == "preloop" $include "./modules/25_irrigation/pot_irrig_may26/preloop.gms"
$Ifi "%phase%" == "presolve" $include "./modules/25_irrigation/pot_irrig_may26/presolve.gms"
$Ifi "%phase%" == "postsolve" $include "./modules/25_irrigation/pot_irrig_may26/postsolve.gms"
*######################## R SECTION END (PHASES) ###############################
