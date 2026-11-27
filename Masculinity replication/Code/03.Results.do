*--------------------------------------------------------------
* 1. DENSITIES OF THE SCORE
*--------------------------------------------------------------

* 1.1 Men vs women: the score separates the genders
twoway ///
    (kdensity xb_typ [aweight=anweight] if man==1 & insamp==1, lcolor(navy) lwidth(medthick)) ///
    (kdensity xb_typ [aweight=anweight] if man==0 & insamp==1, lcolor(maroon) lwidth(medthick) lpattern(dash)), ///
    legend(order(1 "Men" 2 "Women") position(6) rows(1)) ///
    xtitle("Predicted P(man)") ytitle("Density") ///
    title("Predicted P(man) by gender") ///
    graphregion(color(white)) name(fig_gender, replace)
graph export "$out/fig_density_gender.png", width(2400) replace

* 1.2 P(man) before standardizing, men only, by welfare regime
twoway ///
    (kdensity xb_typ [aweight=anweight] if man==1 & insamp==1 & regime==1, lcolor(navy)         lwidth(medthick)) ///
    (kdensity xb_typ [aweight=anweight] if man==1 & insamp==1 & regime==2, lcolor(maroon)       lwidth(medthick)) ///
    (kdensity xb_typ [aweight=anweight] if man==1 & insamp==1 & regime==3, lcolor(forest_green) lwidth(medthick)) ///
    (kdensity xb_typ [aweight=anweight] if man==1 & insamp==1 & regime==4, lcolor(orange)       lwidth(medthick)), ///
    legend(order(1 "Nordic" 2 "Continental & Anglo-Saxon" 3 "Southern" 4 "Central-Eastern") position(6) rows(2)) ///
    xtitle("Predicted P(man)") ytitle("Density") ///
    title("Predicted P(man) among men, by welfare regime") ///
    graphregion(color(white)) name(fig_xb_regime, replace)
graph export "$out/fig_density_xb_regime.png", width(2400) replace

* 1.3 Typicality z (within gender x age group): comparable across regimes.
* It is NOT standardized by country: z within country would force the same
* distribution in every country and remove the differences we want to see.
twoway ///
    (kdensity zga_typ [aweight=anweight] if man==1 & insamp==1 & regime==1, lcolor(navy)         lwidth(medthick)) ///
    (kdensity zga_typ [aweight=anweight] if man==1 & insamp==1 & regime==2, lcolor(maroon)       lwidth(medthick)) ///
    (kdensity zga_typ [aweight=anweight] if man==1 & insamp==1 & regime==3, lcolor(forest_green) lwidth(medthick)) ///
    (kdensity zga_typ [aweight=anweight] if man==1 & insamp==1 & regime==4, lcolor(orange)       lwidth(medthick)), ///
    xline(0, lcolor(gs10) lpattern(dot)) ///
    legend(order(1 "Nordic" 2 "Continental & Anglo-Saxon" 3 "Southern" 4 "Central-Eastern") position(6) rows(2)) ///
    xtitle("Masculine typicality (z within gender and age group; not by country)") ytitle("Density") ///
    title("Masculine typicality among men, by welfare regime") ///
    graphregion(color(white)) name(fig_zga_regime, replace)
graph export "$out/fig_density_zga_regime.png", width(2400) replace

* 1.4 Numbers that go with the figure
tabstat zga_typ [aw=anweight] if man==1 & insamp==1, by(regime) statistics(mean sd p10 p50 p90)
tab regime typ5 if man==1 & insamp==1, row nofreq


*--------------------------------------------------------------
* 2. ORIENTATIVE RESULTS: outcomes by typicality band (men)
*--------------------------------------------------------------
* Sample: men with the score and all determinants (insamp3==1).
* Orientative only: country fixed effects and age group. typ5 is defined within
* age group, so age is orthogonal to the bands by construction; i.age_cat is kept
* because age predicts the outcomes (precision), not to remove confounding.

* 2.1 Raw means by band
tabstat stflife_2 depression_2 hostile_sexism_final homophobia_final far_rightvote ///
    [aw=anweight] if man==1 & insamp3==1, by(typ5) statistics(mean n)

* 2.2 INDIVIDUAL HARM: life satisfaction and depression
reg stflife_2 i.typ5 i.country i.age_cat [pw=anweight] if man==1 & insamp3==1, vce(cluster country)
margins typ5
marginsplot, title("Life satisfaction by typicality band (men)") ytitle("Predicted stflife (1-7)") ///
    xtitle("") graphregion(color(white)) name(res_stflife, replace)

reg depression_2 i.typ5 i.country i.age_cat [pw=anweight] if man==1 & insamp3==1, vce(cluster country)
margins typ5
marginsplot, title("Depression (CES-D) by typicality band (men)") ytitle("Predicted depression score") ///
    xtitle("") graphregion(color(white)) name(res_depression, replace)

* 2.3 SOCIAL HARM: hostile sexism, homophobia and far-right vote
reg hostile_sexism_final i.typ5 i.country i.age_cat [pw=anweight] if man==1 & insamp3==1, vce(cluster country)
margins typ5
marginsplot, title("Hostile sexism by typicality band (men)") ytitle("Predicted hostile sexism") ///
    xtitle("") graphregion(color(white)) name(res_sexism, replace)

reg homophobia_final i.typ5 i.country i.age_cat [pw=anweight] if man==1 & insamp3==1, vce(cluster country)
margins typ5
marginsplot, title("Homophobia by typicality band (men)") ytitle("Predicted homophobia") ///
    xtitle("") graphregion(color(white)) name(res_homophobia, replace)

reg far_rightvote i.typ5 i.country i.age_cat [pw=anweight] if man==1 & insamp3==1, vce(cluster country)
margins typ5
marginsplot, title("Far-right vote by typicality band (men), LPM") ytitle("Predicted probability") ///
    xtitle("") graphregion(color(white)) name(res_farright, replace)

graph combine res_stflife res_depression, rows(1) graphregion(color(white)) name(res_individual, replace)
graph export "$out/fig_orientative_individual.png", width(2800) replace
graph combine res_sexism res_homophobia res_farright, rows(1) graphregion(color(white)) name(res_social, replace)
graph export "$out/fig_orientative_social.png", width(3600) replace




*==============================================================
* A. MAIN MODEL: RIF with country fixed effects
*==============================================================
* Outcome: zga_typ = typicality of men, z within gender x age group (from 01).
* It is already relative to same-age men, so age is not added here.
* (Robustness: add i.age_cat to $CTRL.)
global DET  "i.eisced3 i.income6"
global CTRL "i.father i.partner_in_hh i.same_sex_partner i.unemployed i.domicil i.born_in_country"

* A.1 The five quantiles, one by one (abs() = country fixed effects, via reghdfe)
rifhdreg zga_typ $DET $CTRL [pw=anweight] if man==1 & insamp3==1, ///
    rif(q(10)) abs(country) vce(cluster country)
estimates store m_q10
rifhdreg zga_typ $DET $CTRL [pw=anweight] if man==1 & insamp3==1, ///
    rif(q(30)) abs(country) vce(cluster country)
estimates store m_q30
rifhdreg zga_typ $DET $CTRL [pw=anweight] if man==1 & insamp3==1, ///
    rif(q(50)) abs(country) vce(cluster country)
estimates store m_q50
rifhdreg zga_typ $DET $CTRL [pw=anweight] if man==1 & insamp3==1, ///
    rif(q(70)) abs(country) vce(cluster country)
estimates store m_q70
rifhdreg zga_typ $DET $CTRL [pw=anweight] if man==1 & insamp3==1, ///
    rif(q(90)) abs(country) vce(cluster country)
estimates store m_q90

* A.2 Table for the appendix (the five quantiles)
esttab m_q10 m_q30 m_q50 m_q70 m_q90 using "$out/table_rif_main.rtf", replace ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) drop(_cons)                      ///
    mtitles("q10" "q30" "q50" "q70" "q90") nonumbers

* Common styles (q10 blue, q50 grey, q90 orange)
local s10 `"mcolor("31 120 180") ciopts(recast(rcap) lcolor("31 120 180"))"'
local s50 `"mcolor(gs9) ciopts(recast(rcap) lcolor(gs9))"'
local s90 `"mcolor("217 95 2") ciopts(recast(rcap) lcolor("217 95 2"))"'
local com `"xline(0, lcolor(gs10) lpattern(dash)) graphregion(color(white)) legend(position(6) rows(1))"'

* A.3 FIGURE 1: education, income and unemployment (stacked panels)
coefplot (m_q10, label("q10 (floor)") `s10') (m_q50, label("q50") `s50') (m_q90, label("q90 (ceiling)") `s90'), ///
    keep(2.eisced3 3.eisced3) ///
    coeflabels(2.eisced3 = "Medium" 3.eisced3 = "High") ///
    title("A. Education (vs. low)", size(medsmall) position(11)) ///
    xtitle("") `com' name(pA, replace)

coefplot (m_q10, label("q10 (floor)") `s10') (m_q50, label("q50") `s50') (m_q90, label("q90 (ceiling)") `s90'), ///
    keep(2.income6 3.income6 4.income6 5.income6 6.income6) ///
    coeflabels(2.income6 = "Deciles 3-4" 3.income6 = "Deciles 5-6" 4.income6 = "Deciles 7-8" ///
               5.income6 = "Decile 9" 6.income6 = "Decile 10") ///
    title("B. Income (vs. deciles 1-2)", size(medsmall) position(11)) ///
    xtitle("") `com' name(pB, replace)

coefplot (m_q10, label("q10 (floor)") `s10') (m_q50, label("q50") `s50') (m_q90, label("q90 (ceiling)") `s90'), ///
    keep(1.unemployed) ///
    coeflabels(1.unemployed = "Unemployed") ///
    title("C. Unemployment (vs. not)", size(medsmall) position(11)) ///
    xtitle("Shift in the quantile of typicality") `com' name(pC, replace)

grc1leg pA pB pC, cols(1) legendfrom(pA) position(6) xcommon ///
    xsize(7) ysize(9) graphregion(color(white)) ///
    note("Country FE; 95% CI, SE clustered by country.", size(vsmall)) ///
    name(fig_main1, replace)
graph export "$out/fig_main1_edu_inc_unemp.png", width(2400) replace

* A.4 FIGURE 2: fatherhood and partner (one row, own scales)
coefplot (m_q10, label("q10 (floor)") `s10') (m_q50, label("q50") `s50') (m_q90, label("q90 (ceiling)") `s90'), ///
    keep(1.father) ///
    coeflabels(1.father = "Father") ///
    title("D. Fatherhood (vs. not)", size(medsmall) position(11)) ///
    xtitle("Shift in the quantile of typicality") `com' name(pD, replace)

coefplot (m_q10, label("q10 (floor)") `s10') (m_q50, label("q50") `s50') (m_q90, label("q90 (ceiling)") `s90'), ///
    keep(1.partner_in_hh 1.same_sex_partner) ///
    coeflabels(1.partner_in_hh = "Partner in HH" 1.same_sex_partner = "Same-sex partner") ///
    title("E. Partner (vs. none; same-sex vs. opposite-sex)", size(medsmall) position(11)) ///
    xtitle("Shift in the quantile of typicality") `com' name(pE, replace)

grc1leg pD pE, rows(1) legendfrom(pD) position(6) ///
    xsize(11) ysize(4) graphregion(color(white)) ///
    note("Country FE; 95% CI, SE clustered by country.", size(vsmall)) ///
    name(fig_main2, replace)
graph export "$out/fig_main2_father_partner.png", width(2800) replace