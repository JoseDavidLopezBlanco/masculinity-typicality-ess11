




*--------------------------------------------------------------
* 1. DETERMINANTS
*--------------------------------------------------------------

* --- 1.1 Education (social stratification) ---
* Low = below upper secondary; Medium = upper secondary + post-secondary
* non-tertiary; High = tertiary. Keeping tertiary clearly apart makes the
* gradient easier to read. "Other" (eisced==55) is left missing.
gen byte eisced3 = .
replace eisced3 = 1 if inrange(eisced, 1, 2)
replace eisced3 = 2 if inrange(eisced, 3, 5)
replace eisced3 = 3 if inrange(eisced, 6, 7)
label define eisced3_lbl 1 "Low" 2 "Medium" 3 "High", replace
label values eisced3 eisced3_lbl
label var eisced3 "Education (3 categories)"
tab eisced eisced3, m
* Missing is about 0.8% 

* --- 1.2 Household income (social stratification) ---
* Income is missing for many respondents (refusal / don't know). Instead of
* multiple imputation (the later models already bootstrap/cluster SEs), the
* missing are kept as their own category (7). Multiple imputation is left as
* a last resort if a reviewer asks for it.
gen byte income6 = .
replace income6 = 1 if inrange(hinctnta, 1, 2)
replace income6 = 2 if inrange(hinctnta, 3, 4)
replace income6 = 3 if inrange(hinctnta, 5, 6)
replace income6 = 4 if inrange(hinctnta, 7, 8)
replace income6 = 5 if hinctnta==9
replace income6 = 6 if hinctnta==10
replace income6 = 7 if missing(hinctnta)
label define income6 1 "Deciles 1-2" 2 "Deciles 3-4" 3 "Deciles 5-6"          ///
                     4 "Deciles 7-8" 5 "Decile 9" 6 "Decile 10" 7 "Refusal/DK", replace
label values income6 income6
label var income6 "Household income (6 groups of deciles + refusal/DK)"
tab hinctnta income6, m



* --- 1.3 Family: partner and children in the household ---
* Built from the household grid (rshipa2-rshipa13: relationship of each household
* member to the respondent; gndr2-gndr13: their gender).
gen byte partner_in_hh    = 0
gen byte same_sex_partner = 0
gen byte child_in_hh      = 0
foreach j of numlist 2/13 {
    capture confirm variable rshipa`j'      // the grid may have fewer than 13 members
    if !_rc {
        replace partner_in_hh    = 1 if rshipa`j'==1 & !missing(rshipa`j')
        replace same_sex_partner = 1 if rshipa`j'==1 & gndr`j'==gndr & !missing(gndr`j', gndr)
        replace child_in_hh      = 1 if rshipa`j'==2 & !missing(rshipa`j')
    }
}
label var partner_in_hh    "Partner lives in the household"
label var same_sex_partner "Partner in the household is of the same gender"
label var child_in_hh      "Child lives in the household"

* A same-sex partner is always also a partner: the coefficient of same_sex_partner
* is "same-sex vs opposite-sex partner" and that of partner_in_hh is "partner vs none".
assert partner_in_hh==1 if same_sex_partner==1

* Father = has a child in the household now, or has ever had one living there
* (chldhhe: 1 = yes, 2 = no). It is a co-residence measure: a man with
* non-resident children and no past co-residence is coded 0.
gen byte father = .
replace father = 1 if child_in_hh==1 | chldhhe==1
replace father = 0 if child_in_hh==0 & chldhhe==2
label var father "Has (had) children living in the household"
tab child_in_hh chldhhe, m
tab father if man==1, m

* --- 1.4 Labour status and origin ---
* unemployed: marked "unemployed, actively looking for a job" in the last 7 days
* (reference = everybody else, including retired, students, inactive).
gen byte unemployed = uempla if inlist(uempla, 0, 1)
label var unemployed "Unemployed, actively looking (last 7 days)"

* born_in_country: 1 = born in the country, 0 = not
gen byte born_in_country = (brncntr==1) if inlist(brncntr, 1, 2)
label var born_in_country "Born in the country of residence"

* domicil (type of area) enters later as a factor variable, as it is.

* --- 1.5 Sample for the determinants models ---
gen byte insamp2 = !missing(eisced3, income6, father, partner_in_hh,       ///
    same_sex_partner, unemployed, domicil, born_in_country, anweight, country)
count if insamp2==1

* insamp3 = has the score (insamp, from 01) AND all the determinants
gen byte insamp3 = (insamp==1 & insamp2==1)
count if insamp==1 & man==1
count if insamp3==1 & man==1       // share lost among men: about 3.5% in our run
tab regime typ5 if man==1 & insamp3==1


*--------------------------------------------------------------
* 2. OUTCOMES: individual harm / social harm
*--------------------------------------------------------------

* ===== 2.1 INTROSPECTIVE SELF-DAMAGE =====
* Expected to operate through non-conformity (men who fall short).
* First, subjective well-being, measured with the
* cognitive self-assessment of life satisfaction (Pavot & Diener, 1993).

* --- 2.1.1 Life satisfaction ---
tab stflife
* Very few people give low scores: the bottom five categories (0-4) are merged
* to balance the scale (1 = 0-4, 2 = 5, ..., 7 = 10). Missing < 1%.
recode stflife (0 1 2 3 4=1) (5=2) (6=3) (7=4) (8=5) (9=6) (10=7), gen(stflife_2)
label var stflife_2 "Life satisfaction (1 = 0-4 ... 7 = 10)"
tab stflife stflife_2, m

* --- 2.1.2 Depression: CES-D 8-item scale ---
* Second dimension: mental health. ESS11 carries the CES-D-8 (how often in the
* last week the respondent felt depressed, felt everything was an effort, slept
* restlessly, was happy, felt lonely, enjoyed life, felt sad, could not get going).
* "Happy" and "enjoyed life" are positive items (they also act as attention checks):
* reversed so that higher = more depressive symptoms. Items run 1-4.
gen wrhpp_inv = 5 - wrhpp
gen enjlf_inv = 5 - enjlf
alpha fltdpr flteeff slprl wrhpp_inv fltlnl enjlf_inv fltsd cldgng, item

gen depression = fltdpr + flteeff + slprl + wrhpp_inv + fltlnl + enjlf_inv + fltsd + cldgng
label var depression "CES-D 8 (8-32; higher = more depressive symptoms)"

* The scale runs 8-32 and the top is very skewed: scores above 24 (about 2% of
* respondents) are top-coded at 24. Listwise: missing if any item is missing (~2%).
recode depression (24/32=24), gen(depression_2)
label var depression_2 "CES-D 8, top-coded at 24"
sum depression depression_2

* ===== 2.2 EXTROVERTIVE OUT-DAMAGE =====
* Expected to operate through hyper-conformity (men who exceed).

* --- 2.2.1 Hostile sexism ---
* Non-response is high (about 12%): social desirability is likely.
* Mean of three items, kept if at least two are answered.
alpha wsekpwr weasoff wexashr, item
egen hostile_sexism = rowmean(wsekpwr weasoff wexashr)
egen n_items_hs     = rownonmiss(wsekpwr weasoff wexashr)
gen hostile_sexism_final = hostile_sexism if n_items_hs>=2
label var hostile_sexism_final "Hostile sexism (mean of 3 items)"

* --- 2.2.2 Homophobia ---
* hmsfmlsh ("would be ashamed if a close family member was gay or lesbian") points
* in the opposite direction to the other two: reversed (6 - x) 
* Higher = more homophobic (if the items run 1 = agree strongly).
gen hmsfmlsh_inv = 6 - hmsfmlsh
alpha freehms hmsfmlsh_inv hmsacld, item
egen homophobia          = rowmean(freehms hmsfmlsh_inv hmsacld)
egen n_items_homophobia  = rownonmiss(freehms hmsfmlsh_inv hmsacld)
gen homophobia_final = homophobia if n_items_homophobia>=2
label var homophobia_final "Homophobia (mean of 3 items)"

corr hostile_sexism_final homophobia_final if man==1 & insamp3==1

* --- 2.2.3 Far-right vote ---
* Parties classified with The PopuList (Rooduijn et al., 2024, BJPS 54(3): 969-978),
* country by country. The party codes are those of each country's ESS vote variable.
*   Countries without a vote variable coded here: IE, IS, RS (far_rightvote = missing).
* Non-voters have a missing party and stay missing; any other party is 0.
tab vote

gen byte far_rightvote = .

* Austria
replace far_rightvote = 0 if cntry=="AT" & !missing(prtvtdat)
replace far_rightvote = 1 if cntry=="AT" & prtvtdat==3
* Belgium
replace far_rightvote = 0 if cntry=="BE" & !missing(prtvtebe)
replace far_rightvote = 1 if cntry=="BE" & (prtvtebe==3 | prtvtebe==6)
* Bulgaria
replace far_rightvote = 0 if cntry=="BG" & !missing(prtvtfbg)
replace far_rightvote = 1 if cntry=="BG" & (prtvtfbg==2 | prtvtfbg==6 | prtvtfbg==8)
* Switzerland
replace far_rightvote = 0 if cntry=="CH" & !missing(prtvthch)
replace far_rightvote = 1 if cntry=="CH" & (prtvthch==1 | prtvthch==9 | prtvthch==10)
* Cyprus
replace far_rightvote = 0 if cntry=="CY" & !missing(prtvtccy)
replace far_rightvote = 1 if cntry=="CY" & (prtvtccy==9 | prtvtccy==10)
* Germany (first and second vote)
replace far_rightvote = 0 if cntry=="DE" & (!missing(prtvgde1) | !missing(prtvgde2))
replace far_rightvote = 1 if cntry=="DE" & (prtvgde1==6 | prtvgde2==6)
* Estonia
replace far_rightvote = 0 if cntry=="EE" & !missing(prtvtiee)
replace far_rightvote = 1 if cntry=="EE" & prtvtiee==6
* Spain
replace far_rightvote = 0 if cntry=="ES" & !missing(prtvtges)
replace far_rightvote = 1 if cntry=="ES" & prtvtges==3
* Finland
replace far_rightvote = 0 if cntry=="FI" & !missing(prtvtffi)
replace far_rightvote = 1 if cntry=="FI" & prtvtffi==8
* France
replace far_rightvote = 0 if cntry=="FR" & !missing(prtvtffr)
replace far_rightvote = 1 if cntry=="FR" & (prtvtffr==7 | prtvtffr==8 | prtvtffr==9)
* United Kingdom
replace far_rightvote = 0 if cntry=="GB" & !missing(prtvtdgb)
replace far_rightvote = 1 if cntry=="GB" & (prtvtdgb==7 | prtvtdgb==8)
* Greece
replace far_rightvote = 0 if cntry=="GR" & !missing(prtvtegr)
replace far_rightvote = 1 if cntry=="GR" & (prtvtegr==5 | prtvtegr==6 | prtvtegr==7)
* Croatia
replace far_rightvote = 0 if cntry=="HR" & !missing(prtvtchr)
replace far_rightvote = 1 if cntry=="HR" & (prtvtchr==1 | prtvtchr==3 | prtvtchr==4)
* Hungary
replace far_rightvote = 0 if cntry=="HU" & !missing(prtvthhu)
replace far_rightvote = 1 if cntry=="HU" & (prtvthhu==1 | prtvthhu==5 | prtvthhu==6)
* Italy
replace far_rightvote = 0 if cntry=="IT" & !missing(prtvteit)
replace far_rightvote = 1 if cntry=="IT" & (prtvteit==1 | prtvteit==4)
* Lithuania (three vote variables)
replace far_rightvote = 0 if cntry=="LT" & !missing(prtvclt1)
replace far_rightvote = 1 if cntry=="LT" & (prtvclt1==7 | prtvclt2==7 | prtvclt3==7)
* Latvia
replace far_rightvote = 0 if cntry=="LV" & !missing(prtvtblv)
replace far_rightvote = 1 if cntry=="LV" & prtvtblv==11
* Netherlands
replace far_rightvote = 0 if cntry=="NL" & !missing(prtvtinl)
replace far_rightvote = 1 if cntry=="NL" & (prtvtinl==3 | prtvtinl==13 | prtvtinl==16 | prtvtinl==17)
* Norway
replace far_rightvote = 0 if cntry=="NO" & !missing(prtvtcno)
replace far_rightvote = 1 if cntry=="NO" & prtvtcno==8
* Poland
replace far_rightvote = 0 if cntry=="PL" & !missing(prtvtfpl)
replace far_rightvote = 1 if cntry=="PL" & (prtvtfpl==2 | prtvtfpl==5)
* Portugal
replace far_rightvote = 0 if cntry=="PT" & !missing(prtvtept)
replace far_rightvote = 1 if cntry=="PT" & prtvtept==5
* Sweden
replace far_rightvote = 0 if cntry=="SE" & !missing(prtvtese)
replace far_rightvote = 1 if cntry=="SE" & prtvtese==8
* Slovenia
replace far_rightvote = 0 if cntry=="SI" & !missing(prtvtgsi)
replace far_rightvote = 1 if cntry=="SI" & (prtvtgsi==6 | prtvtgsi==8 | prtvtgsi==9)
* Slovakia
replace far_rightvote = 0 if cntry=="SK" & !missing(prtvtesk)
replace far_rightvote = 1 if cntry=="SK" & (prtvtesk==3 | prtvtesk==4)

label var far_rightvote "Voted for a far-right party (PopuList)"
tab cntry far_rightvote, m row


*--------------------------------------------------------------
* 3. SAVE
*--------------------------------------------------------------
save "$derived/ess11_analysis.dta", replace
