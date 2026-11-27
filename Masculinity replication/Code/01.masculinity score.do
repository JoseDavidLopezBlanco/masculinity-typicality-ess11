*==============================================================
* 01_build_variables.do
*
* Project : Determinants and consequences of violating/amplifying
*           gender-typical behaviours (masculinity typicality)
* Data    : European Social Survey, Round 11 (edition 4.2, ESS11e04_2.dta)
*           Not redistributed here: download from its website
* Purpose : Sample selection, country regimes, cohorts, and construction
*           of the typicality score.
* Stata   : version 18
* Authors : José David López Blanco and Tomás Cano.
* Last run: [add date]
*==============================================================
*--------------------------------------------------------------
* 0. PATHS AND LOG
*--------------------------------------------------------------
* Paths are set once in 00_master.do. Only if you run this file on its own,
* edit the root folder below.
if "$root" == "" {
    global root "C:\Users\Lenovo\OneDrive\Sociology of Gender\Masculinity replication\"   // <<< EDIT THIS LINE ONLY
}

global data    "$root\data\raw"
global derived "$root\data\derived"
global out     "$root\results"
global logs    "$root\logs"
global code    "$root\code"

capture mkdir "$derived"
capture mkdir "$out"
capture mkdir "$logs"
cd "$root"
capture log close
log using "$logs\01_masculinity_score.log", replace text

use "$data\ESS11e04_2.dta", clear

*--------------------------------------------------------------
* 1. SAMPLE AND CONTEXT
*--------------------------------------------------------------

* --- 1.1 Cisgender sample ---
* Typicality scores are relative to the sample they are derived from and
* rely on the gender binary (Fleming et al., p. 733).
* We therefore keep only respondents whose gender identity matches their sex.
* nobingnd: 1 = man, 2 = woman (non-binary identification)
gen byte cis = (nobingnd==1 & gndr==1) | (nobingnd==2 & gndr==2) ///
    if !missing(nobingnd, gndr)

count
keep if cis==1
count

assert inlist(gndr, 1, 2)
gen byte man = (gndr==1)

* --- 1.2 Country and welfare regime ---
encode cntry, gen(country)

* Regimes are defined on the ISO country code (cntry), not on the -encode-
* numeric code, so they do not depend on the alphabetical order of this file.
gen regime = .
replace regime = 1 if inlist(cntry, "FI", "IS", "NO", "SE")
replace regime = 2 if inlist(cntry, "AT", "BE", "CH", "DE", "FR", "NL", "GB", "IE")
replace regime = 3 if inlist(cntry, "CY", "ES", "GR", "IT", "PT")
replace regime = 4 if inlist(cntry, "BG", "EE", "HR", "HU", "LT", "LV", "PL", "RS")
replace regime = 4 if inlist(cntry, "SI", "SK")
replace regime = 6 if inlist(cntry, "IL", "ME", "UA")
label define regime_lbl 1 "Nordic" 2 "Continental & Anglo-Saxon" ///
    3 "Southern" 4 "Central-Eastern" 6 "Other", replace
label values regime regime_lbl

assert !missing(regime)     // every country must have a regime

* Regime 6 ("Other") is excluded from the analysis.
* Justification for excluding Montenegro: see A1_appendix_montenegro.do
tab cntry regime, m
drop if regime==6

* --- 1.3 Age group ---
* Reference group for the typicality score: accountability (doing gender) is
* assumed to operate relative to people of the same gender and age, so the score is
* standardized within gender x age group (section 2.3.5).
gen age_cat = .
replace age_cat = 1 if inrange(agea, 15, 29)
replace age_cat = 2 if inrange(agea, 30, 44)
replace age_cat = 3 if inrange(agea, 45, 59)
replace age_cat = 4 if inrange(agea, 60, 74)
replace age_cat = 5 if agea>=75 & agea<.
label define age_cat_lbl 1 "15-29" 2 "30-44" 3 "45-59" 4 "60-74" 5 "75+", replace
label values age_cat age_cat_lbl
tab age_cat, m
tab age_cat gndr, col


*--------------------------------------------------------------
* 2.1. DOING GENDER (objective dimension)
*--------------------------------------------------------------

* --- Construct 1. Body self-regulation ---

* Implausible heights and weights are set to missing
replace height  = . if !inrange(height, 100, 220)
replace weighta = . if !inrange(weighta, 30, 250)

gen height_in_m = height/100
gen bmi = weighta/(height_in_m)^2

* BMI > 40 is implausible in self-reports: treated as "no data".
* (Without this line, respondents with BMI > 40 would have a missing bmi_cat
* and would be silently dropped from the score.)
replace bmi = . if bmi > 40

gen bmi_cat = .
replace bmi_cat = 1 if bmi < 18.5
replace bmi_cat = 2 if bmi >= 18.5 & bmi < 25
replace bmi_cat = 3 if bmi >= 25   & bmi < 30
replace bmi_cat = 4 if bmi >= 30   & bmi <= 40
replace bmi_cat = 5 if missing(bmi)
label define bmi_cat 1 "Underweight" 2 "Healthy weight" 3 "Overweight" ///
    4 "Obese" 5 "No data", replace
label values bmi_cat bmi_cat
tab bmi_cat, m
assert !missing(bmi_cat)

* [DIAGNOSTIC] Why a "No data" category? BMI missingness is associated with gender
* (4.4% men vs 7.1% women in an earlier run; re-check)
tab gndr if bmi_cat==5
gen miss_bmi = (bmi_cat==5)
tab gndr miss_bmi, chi2 col
drop miss_bmi


* --- Construct 2. Domestic work and care ---

* hlpfmly: 1 = has cared for/helped family in the last 7 days, 2 = has not
replace hlpfmly = . if !inrange(hlpfmly, 1, 2)
tab hlpfmly, m

* hlpfmhr is asked only to those with hlpfmly==1 (~70% structurally "not applicable"),
* so it does NOT enter on its own: it enters through hours_help, which includes it.
replace hlpfmhr = . if hlpfmhr>55 & !missing(hlpfmhr)

gen hours_help = .
replace hours_help = 1 if hlpfmly==2
replace hours_help = 2 if hlpfmhr==55
replace hours_help = 3 if hlpfmhr==1
replace hours_help = 4 if hlpfmhr==2
replace hours_help = 5 if hlpfmhr>=3 & hlpfmhr<=6
label define hours_help 1 "No care" 2 "<1h" 3 "1-10" 4 "11-20" 5 "21+", replace
label values hours_help hours_help
tab hours_help, m
* Remaining missing (~0.9%): not associated with gender in earlier runs (p=.059;
* re-check) -> no extra category: left missing (casewise).

* NOTE: hswrk (main activity in the last 7 days: "doing housework, looking after
* children or others") is deliberately NOT used in the score. It is a main-activity
* category, i.e. a labour-market status indicator, and it overlaps with the
* labour-market variables used in later analyses.


* --- Construct 3. Health behaviours ---

* Alcohol frequency: 1 = every day ... 7 = never
replace alcfreq = . if !inrange(alcfreq, 1, 7)
tab alcfreq, m

* Binge drinking: 1 = never ... 5 = daily. Not asked to those who never drink (.a)
replace alcbnge = . if !inrange(alcbnge, 1, 5)
gen alcbnge_2 = alcbnge
replace alcbnge_2 = 6 if alcfreq==7 & missing(alcbnge)    // does not drink: own category
tab alcbnge_2, m
* NOTE: alcbnge_2==6 coincides with alcfreq==7, so Stata omits one of the two
* dummies in the score regression (collinearity). Harmless for the prediction.

* Tobacco: 1 = smokes daily ... 6 = never smoked (missing <0.2%)
replace cgtsmok = . if !inrange(cgtsmok, 1, 6)
tab cgtsmok, m

* Sport: days in the last 7
gen dosprt_cat = .
replace dosprt_cat = 1 if dosprt==0
replace dosprt_cat = 2 if dosprt==1 | dosprt==2
replace dosprt_cat = 3 if dosprt==3
replace dosprt_cat = 4 if dosprt==4 | dosprt==5
replace dosprt_cat = 5 if dosprt==6 | dosprt==7
label define dosprt_cat 1 "0" 2 "1 or 2 days" 3 "3 days" 4 "4 or 5 days" ///
    5 "6-7 days", replace
label values dosprt_cat dosprt_cat
tab dosprt_cat, m

* [DIAGNOSTIC] Missingness not associated with gender -> no "No data" category
* and no drop: the casewise rule of the score excludes them from the score only,
* they remain in the dataset for the rest of the analysis.
gen miss_dosprt = missing(dosprt_cat)
tab gndr miss_dosprt, chi2 col
drop miss_dosprt

* Diet: 1 = every day ... 7 = never. Categories 7 and 6 are merged
* (less than once a week or never). "_inverse": higher = more frequent.
replace eatveg = . if !inrange(eatveg, 1, 7)
replace eatveg = 6 if eatveg==7
gen eatveg_inverse = 7 - eatveg

replace etfruit = . if !inrange(etfruit, 1, 7)
replace etfruit = 6 if etfruit==7
gen etfruit_inverse = 7 - etfruit

tab eatveg_inverse, m
tab etfruit_inverse, m


* --- Construct 4. Health care use and alternative treatments ---

* Marked = 1, not marked = 0. Items are "mark all that apply": a 0 may also mean
* "none", but it is the only information available.
replace dshltgp = . if !inrange(dshltgp, 0, 1)
replace dshltms = . if !inrange(dshltms, 0, 1)
replace trhltacu = . if !inrange(trhltacu, 0, 1)
replace trhltacp = . if !inrange(trhltacp, 0, 1)
replace trhltcm  = . if !inrange(trhltcm, 0, 1)
replace trhltch  = . if !inrange(trhltch, 0, 1)
replace trhltos  = . if !inrange(trhltos, 0, 1)
replace trhltho  = . if !inrange(trhltho, 0, 1)
replace trhltht  = . if !inrange(trhltht, 0, 1)
replace trhlthy  = . if !inrange(trhlthy, 0, 1)
replace trhltmt  = . if !inrange(trhltmt, 0, 1)
replace trhltpt  = . if !inrange(trhltpt, 0, 1)
replace trhltre  = . if !inrange(trhltre, 0, 1)
replace trhltsh  = . if !inrange(trhltsh, 0, 1)

* Check prevalences: rare items (<1-2%) produce almost empty cells
sum dshltgp dshltms trhltacu trhltacp trhltcm trhltch trhltos trhltho ///
    trhltht trhlthy trhltmt trhltpt trhltre trhltsh


* --- Construct 5. Sociability, social ties and volunteering ---

* sclmeet: 1 = never ... 7 = every day. "Never" (small base) is merged with 2
replace sclmeet = . if !inrange(sclmeet, 1, 7)
replace sclmeet = 2 if sclmeet==1
tab sclmeet, m

* inprdsc: 0 = none ... 6 = 10 or more
replace inprdsc = . if !inrange(inprdsc, 0, 6)
tab inprdsc, m

* sclact: 1 = much less than others ... 5 = much more
replace sclact = . if !inrange(sclact, 1, 5)
tab sclact, m

* volunfp: 1 = yes, 2 = no  -> recoded to 1/0
replace volunfp = . if !inrange(volunfp, 1, 2)
replace volunfp = 0 if volunfp==2
tab volunfp, m


* --- Construct 6. Media use ---

* Internet use: 1 = never ... 5 = every day
replace netusoft = . if !inrange(netusoft, 1, 5)
tab netusoft, m

* netustm (minutes online on a typical day) is asked only to those who use the
* internet "most days" or "every day" (netusoft 4-5). For the rest it is
* structurally "not applicable": own category 0 (not a daily user).
* TODO check: tab netustm if inlist(netusoft,1,2,3), m
*             sum netustm, detail
replace netustm = . if netustm<0 | netustm>1440

gen netustm_cat = .
replace netustm_cat = 0 if inlist(netusoft, 1, 2, 3)
replace netustm_cat = 1 if inlist(netusoft, 4, 5) & netustm<=120
replace netustm_cat = 2 if inlist(netusoft, 4, 5) & netustm>120 & netustm<=240
replace netustm_cat = 3 if inlist(netusoft, 4, 5) & netustm>240 & netustm<.
label define netustm_cat 0 "Not daily user" 1 "<=2h" 2 "2-4h" 3 ">4h", replace
label values netustm_cat netustm_cat
* TODO: 2h and 4h cut-offs are provisional; adjust using netustm percentiles
tab netustm_cat, m


* --- Outside the score: victimisation and fear ---
* Not part of the typicality score; cleaned here for use in later analyses.
replace aesfdrk = . if !inrange(aesfdrk, 1, 4)
replace crmvct  = . if !inrange(crmvct, 1, 2)
replace crmvct  = 0 if crmvct==2


*--------------------------------------------------------------
* 2.2. SUBJECTIVE DIMENSION
*--------------------------------------------------------------

* --- Self-concept traits (0-6 scale, 7 points) ---
* TODO: confirm direction with -label list- / -codebook likrisk-.
* The signs in the score regression (risk and leadership predict men; sensitivity
* and compassion predict women) suggest that 6 = "very much like me". Not reversed.
replace likrisk = . if !inrange(likrisk, 0, 6)
replace liklead = . if !inrange(liklead, 0, 6)
replace sothnds = . if !inrange(sothnds, 0, 6)
replace actcomp = . if !inrange(actcomp, 0, 6)
tab likrisk, m
tab liklead, m
tab sothnds, m
tab actcomp, m

* --- Felt masculinity / femininity (0-6): NOT in the score, used for validation (2.4.3) ---
replace mascfel = . if !inrange(mascfel, 0, 6)
replace femifel = . if !inrange(femifel, 0, 6)
tab mascfel, m
tab femifel, m


* --- Schwartz PVQ-RR: 21 items, 20 ipsatized ---

* a) Short names (pvq_<item> from here on)
rename ipcrtiva pvq_becreative
rename impricha pvq_berich
rename ipeqopta pvq_egalitarism
rename ipshabta pvq_beadmired
rename impsafea pvq_besafe
rename impdiffa pvq_trynewthings
rename ipfrulea pvq_followorders
rename ipudrsta pvq_understandothers
rename ipmodsta pvq_behumble
rename ipgdtima pvq_havegoodtime
rename impfreea pvq_befree
rename iphlppla pvq_helpothers
rename ipsucesa pvq_successful
rename ipstrgva pvq_stronggovernment
rename ipadvnta pvq_seekadventures
rename ipbhprpa pvq_behaveproperly
rename iprspota pvq_berespected
rename iplylfra pvq_beloyal
rename impenva  pvq_carenature
rename imptrada pvq_followtraditions
rename impfuna  pvq_seekfun

* b) Reverse so that high = "like me": r_ = 7 - pvq_
gen r_becreative       = 7 - pvq_becreative       if inrange(pvq_becreative, 1, 6)
gen r_berich           = 7 - pvq_berich           if inrange(pvq_berich, 1, 6)
gen r_egalitarism      = 7 - pvq_egalitarism      if inrange(pvq_egalitarism, 1, 6)
gen r_beadmired        = 7 - pvq_beadmired        if inrange(pvq_beadmired, 1, 6)
gen r_besafe           = 7 - pvq_besafe           if inrange(pvq_besafe, 1, 6)
gen r_trynewthings     = 7 - pvq_trynewthings     if inrange(pvq_trynewthings, 1, 6)
gen r_followorders     = 7 - pvq_followorders     if inrange(pvq_followorders, 1, 6)
gen r_understandothers = 7 - pvq_understandothers if inrange(pvq_understandothers, 1, 6)
gen r_behumble         = 7 - pvq_behumble         if inrange(pvq_behumble, 1, 6)
gen r_havegoodtime     = 7 - pvq_havegoodtime     if inrange(pvq_havegoodtime, 1, 6)
gen r_befree           = 7 - pvq_befree           if inrange(pvq_befree, 1, 6)
gen r_helpothers       = 7 - pvq_helpothers       if inrange(pvq_helpothers, 1, 6)
gen r_successful       = 7 - pvq_successful       if inrange(pvq_successful, 1, 6)
gen r_stronggovernment = 7 - pvq_stronggovernment if inrange(pvq_stronggovernment, 1, 6)
gen r_seekadventures   = 7 - pvq_seekadventures   if inrange(pvq_seekadventures, 1, 6)
gen r_behaveproperly   = 7 - pvq_behaveproperly   if inrange(pvq_behaveproperly, 1, 6)
gen r_berespected      = 7 - pvq_berespected      if inrange(pvq_berespected, 1, 6)
gen r_beloyal          = 7 - pvq_beloyal          if inrange(pvq_beloyal, 1, 6)
gen r_carenature       = 7 - pvq_carenature       if inrange(pvq_carenature, 1, 6)
gen r_followtraditions = 7 - pvq_followtraditions if inrange(pvq_followtraditions, 1, 6)
gen r_seekfun          = 7 - pvq_seekfun          if inrange(pvq_seekfun, 1, 6)

* List of the 21 reversed items (used below to avoid repeating it)
local pvq_r r_becreative r_berich r_egalitarism r_beadmired r_besafe        ///
    r_trynewthings r_followorders r_understandothers r_behumble             ///
    r_havegoodtime r_befree r_helpothers r_successful r_stronggovernment    ///
    r_seekadventures r_behaveproperly r_berespected r_beloyal               ///
    r_carenature r_followtraditions r_seekfun

* c) Quality filters (Schwartz's cleaning rules): (i) at least 15 of the 21 items
*    answered; (ii) no more than 80% of the answered items on the same scale point
egen n_pvq = rownonmiss(`pvq_r')

egen same_1 = anycount(`pvq_r'), values(1)
egen same_2 = anycount(`pvq_r'), values(2)
egen same_3 = anycount(`pvq_r'), values(3)
egen same_4 = anycount(`pvq_r'), values(4)
egen same_5 = anycount(`pvq_r'), values(5)
egen same_6 = anycount(`pvq_r'), values(6)
egen max_same = rowmax(same_1 same_2 same_3 same_4 same_5 same_6)

* Thresholds (change here for sensitivity analyses)
local pvq_min_items 15      // minimum number of answered items
local pvq_max_share .8      // maximum share of answers on the same scale point

* Respondents with no answered item (n_pvq==0) get pvq_ok = 0 (not missing).
gen byte pvq_ok = (n_pvq>=`pvq_min_items') & (max_same/n_pvq<=`pvq_max_share')
tab pvq_ok, m

* [DIAGNOSTIC] Why respondents fail the filter, and where
tab n_pvq if pvq_ok==0, m
count if n_pvq>=`pvq_min_items' & pvq_ok==0      // fail only the straight-lining rule
tab cntry pvq_ok, row

* d) MRAT: individual mean of answered items (only with quality filter)
egen pvq_mean_all = rowmean(`pvq_r')
gen pvq_mean = pvq_mean_all if pvq_ok==1

* e) Ipsatization by item: ips_ = r_ - individual mean.
*    ips_stronggovernment is NOT created: the 21 ips_ sum to ~0, so one must be left out.
gen double ips_becreative       = r_becreative       - pvq_mean if pvq_ok==1
gen double ips_berich           = r_berich           - pvq_mean if pvq_ok==1
gen double ips_egalitarism      = r_egalitarism      - pvq_mean if pvq_ok==1
gen double ips_beadmired        = r_beadmired        - pvq_mean if pvq_ok==1
gen double ips_besafe           = r_besafe           - pvq_mean if pvq_ok==1
gen double ips_trynewthings     = r_trynewthings     - pvq_mean if pvq_ok==1
gen double ips_followorders     = r_followorders     - pvq_mean if pvq_ok==1
gen double ips_understandothers = r_understandothers - pvq_mean if pvq_ok==1
gen double ips_behumble         = r_behumble         - pvq_mean if pvq_ok==1
gen double ips_havegoodtime     = r_havegoodtime     - pvq_mean if pvq_ok==1
gen double ips_befree           = r_befree           - pvq_mean if pvq_ok==1
gen double ips_helpothers       = r_helpothers       - pvq_mean if pvq_ok==1
gen double ips_successful       = r_successful       - pvq_mean if pvq_ok==1
gen double ips_seekadventures   = r_seekadventures   - pvq_mean if pvq_ok==1
gen double ips_behaveproperly   = r_behaveproperly   - pvq_mean if pvq_ok==1
gen double ips_berespected      = r_berespected      - pvq_mean if pvq_ok==1
gen double ips_beloyal          = r_beloyal          - pvq_mean if pvq_ok==1
gen double ips_carenature       = r_carenature       - pvq_mean if pvq_ok==1
gen double ips_followtraditions = r_followtraditions - pvq_mean if pvq_ok==1
gen double ips_seekfun          = r_seekfun          - pvq_mean if pvq_ok==1

label var ips_becreative       "PVQ ipsatized (higher = more like me): Important to think new ideas and being creative"
label var ips_berich           "PVQ ipsatized (higher = more like me): Important to be rich, have money and expensive things"
label var ips_egalitarism      "PVQ ipsatized (higher = more like me): Important that people are treated equally and have equal opportunities"
label var ips_beadmired        "PVQ ipsatized (higher = more like me): Important to show abilities and be admired"
label var ips_besafe           "PVQ ipsatized (higher = more like me): Important to live in secure and safe surroundings"
label var ips_trynewthings     "PVQ ipsatized (higher = more like me): Important to try new and different things in life"
label var ips_followorders     "PVQ ipsatized (higher = more like me): Important to do what is told and follow rules"
label var ips_understandothers "PVQ ipsatized (higher = more like me): Important to understand different people"
label var ips_behumble         "PVQ ipsatized (higher = more like me): Important to be humble and modest, not draw attention"
label var ips_havegoodtime     "PVQ ipsatized (higher = more like me): Important to have a good time"
label var ips_befree           "PVQ ipsatized (higher = more like me): Important to make own decisions and be free"
label var ips_helpothers       "PVQ ipsatized (higher = more like me): Important to help people and care for others well-being"
label var ips_successful       "PVQ ipsatized (higher = more like me): Important to be successful and that people recognise achievements"
label var ips_seekadventures   "PVQ ipsatized (higher = more like me): Important to seek adventures and have an exciting life"
label var ips_behaveproperly   "PVQ ipsatized (higher = more like me): Important to behave properly"
label var ips_berespected      "PVQ ipsatized (higher = more like me): Important to get respect from others"
label var ips_beloyal          "PVQ ipsatized (higher = more like me): Important to be loyal to friends and devote to people close"
label var ips_carenature       "PVQ ipsatized (higher = more like me): Important to care for nature and environment"
label var ips_followtraditions "PVQ ipsatized (higher = more like me): Important to follow traditions and customs"
label var ips_seekfun          "PVQ ipsatized (higher = more like me): Important to seek fun and things that give pleasure"

* [DIAGNOSTIC] All 20 ips_ are missing together (quality filter), and not at random:
* check by gender
gen miss_pvq = (pvq_ok!=1)
tab gndr miss_pvq, chi2 col
drop miss_pvq


*--------------------------------------------------------------
* MISSING-VALUE SUMMARY of everything that enters the score
*--------------------------------------------------------------
misstable summarize bmi_cat hlpfmly hours_help alcfreq alcbnge_2             ///
    cgtsmok dosprt_cat eatveg_inverse etfruit_inverse dshltgp dshltms         ///
    trhltacu trhltacp trhltcm trhltch trhltos trhltho trhltht trhlthy         ///
    trhltmt trhltpt trhltre trhltsh                                           ///
    sclmeet inprdsc sclact volunfp netusoft netustm_cat                       ///
    likrisk liklead sothnds actcomp                                           ///
    ips_becreative ips_berich ips_egalitarism ips_beadmired ips_besafe        ///
    ips_trynewthings ips_followorders ips_understandothers ips_behumble       ///
    ips_havegoodtime ips_befree ips_helpothers ips_successful                 ///
    ips_seekadventures ips_behaveproperly ips_berespected ips_beloyal         ///
    ips_carenature ips_followtraditions ips_seekfun


*--------------------------------------------------------------
* 2.3. TYPICALITY SCORE (one LPM with all items)
*--------------------------------------------------------------

* 2.3.1 PVQ: respondents who pass the quality filter but left one item blank
*       get 0 (= their own mean, which is what ipsatization implies). This way
*       the casewise rule only drops those who do NOT pass the filter
*       (pvq_ok!=1), not the union of item gaps.
replace ips_becreative       = 0 if pvq_ok==1 & missing(ips_becreative)
replace ips_berich           = 0 if pvq_ok==1 & missing(ips_berich)
replace ips_egalitarism      = 0 if pvq_ok==1 & missing(ips_egalitarism)
replace ips_beadmired        = 0 if pvq_ok==1 & missing(ips_beadmired)
replace ips_besafe           = 0 if pvq_ok==1 & missing(ips_besafe)
replace ips_trynewthings     = 0 if pvq_ok==1 & missing(ips_trynewthings)
replace ips_followorders     = 0 if pvq_ok==1 & missing(ips_followorders)
replace ips_understandothers = 0 if pvq_ok==1 & missing(ips_understandothers)
replace ips_behumble         = 0 if pvq_ok==1 & missing(ips_behumble)
replace ips_havegoodtime     = 0 if pvq_ok==1 & missing(ips_havegoodtime)
replace ips_befree           = 0 if pvq_ok==1 & missing(ips_befree)
replace ips_helpothers       = 0 if pvq_ok==1 & missing(ips_helpothers)
replace ips_successful       = 0 if pvq_ok==1 & missing(ips_successful)
replace ips_seekadventures   = 0 if pvq_ok==1 & missing(ips_seekadventures)
replace ips_behaveproperly   = 0 if pvq_ok==1 & missing(ips_behaveproperly)
replace ips_berespected      = 0 if pvq_ok==1 & missing(ips_berespected)
replace ips_beloyal          = 0 if pvq_ok==1 & missing(ips_beloyal)
replace ips_carenature       = 0 if pvq_ok==1 & missing(ips_carenature)
replace ips_followtraditions = 0 if pvq_ok==1 & missing(ips_followtraditions)
replace ips_seekfun          = 0 if pvq_ok==1 & missing(ips_seekfun)

* 2.3.2 Model specification, defined as blocks (used again in 2.4.4).
* Notes:
*   - bmi_cat includes category 5 "No data" (BMI missingness is associated with gender).
*   - hlpfmly does NOT enter: redundant with hours_help (hours_help==1 <=> hlpfmly==2).
*   - hswrk does NOT enter (labour-market status indicator; see Construct 2).
*   - alcwkdy/alcwknd (grams) and nwspol are excluded; aesfdrk and crmvct too
*     (victimisation and fear).
*   - Factor variables (i.) for ordinal items with a non-linear relation; linear for
*     binary items, the 0-6 self-concept scales and the 20 ipsatized values.
global blk_body   i.bmi_cat i.hours_help

global blk_health i.alcfreq i.alcbnge_2 i.cgtsmok i.dosprt_cat ///
                  i.eatveg_inverse i.etfruit_inverse

global blk_care   dshltgp dshltms ///
                  trhltacu trhltacp trhltcm trhltch trhltos trhltho ///
                  trhltht trhlthy trhltmt trhltpt trhltre trhltsh

global blk_social i.sclmeet i.inprdsc sclact volunfp netusoft i.netustm_cat

global blk_traits likrisk liklead sothnds actcomp

global blk_values ips_becreative ips_berich ips_egalitarism ips_beadmired ///
                  ips_besafe ips_trynewthings ips_followorders ///
                  ips_understandothers ips_behumble ips_havegoodtime ///
                  ips_befree ips_helpothers ips_successful ips_seekadventures ///
                  ips_behaveproperly ips_berespected ips_beloyal ///
                  ips_carenature ips_followtraditions ips_seekfun

global score_spec $blk_body $blk_health $blk_care $blk_social $blk_traits $blk_values

* 2.3.2b Centered and squared age: the first step must not learn "woman" from age
gen double age_c  = (agea - 50)/10
gen double age_c2 = age_c^2
global score_age "$score_spec age_c age_c2"

* 2.3.3 Main regression (with age)
reg man $score_age [pw=anweight] if !missing(age_cat, country, agea), vce(cluster country)
* Stata omits 6.alcbnge_2 ("does not drink"): it coincides with alcfreq==7 ("never").
* Harmless for the prediction. Single coefficients of the ips_ items are relative to
* the omitted item (stronggovernment) and should not be interpreted one by one.
estimates store score_M

gen byte insamp = e(sample)
count if insamp==1
tab gndr if insamp==1
scalar r2_M = e(r2)
di "R2 of the model (with age terms) = " %6.4f r2_M

* 2.3.4 Linear prediction WITHOUT the age part (this is typicality:
*       behaviours and values)
estimates restore score_M      // make sure _b[] refers to the main model

predict double xb_full if insamp==1, xb

* CHECK 1: with an intercept and weights, OLS residuals sum to zero, so the
* weighted mean of the prediction must equal the weighted mean of -man-.
sum man xb_full [aw=anweight] if insamp==1

gen double xb_typ = xb_full - (_b[age_c]*age_c + _b[age_c2]*age_c2) if insamp==1
drop xb_full

* CHECK 2: xb_typ must equal the prediction obtained by setting age to 50
* (age_c = 0, age_c2 = 0). The difference should be ~0 (rounding only).
preserve
    replace age_c  = 0
    replace age_c2 = 0
    predict double xb_at50 if insamp==1, xb
    gen double diff_chk = xb_at50 - xb_typ
    sum diff_chk
    assert abs(diff_chk) < 1e-8 if insamp==1
restore

label var xb_typ "Linear prediction of being a man from the behaviours-and-values LPM, without age"
sum xb_typ if insamp==1, detail
count if xb_typ<0 & insamp==1
count if xb_typ>1 & xb_typ<. & insamp==1

* 2.3.5 Standardization within gender x age group (unweighted, pooled across countries)
* Reference group: same-gender peers of the same age. Accountability (doing gender)
* is assumed to operate relative to age peers. Standardizing only within gender
* would still carry age through the behaviours (2.3.4 removes only the direct age term).
bysort man age_cat: egen xb_mga  = mean(xb_typ)
bysort man age_cat: egen xb_sdga = sd(xb_typ)
gen double zga_typ = (xb_typ - xb_mga)/xb_sdga
drop xb_mga xb_sdga
label var zga_typ "Typicality z-score (within gender x age group)"

* 2.3.6 Typicality, violation/amplification and bands, from zga_typ
gen double typicality = zga_typ if man==1
label var typicality "Typicality of men (z within gender x age group)"

* Continuous measures: distance below / above the average man of the same age group
gen double violation     = cond(typicality<0,  abs(typicality), 0) if !missing(typicality)
gen double amplification = cond(typicality>=0, typicality,      0) if !missing(typicality)
gen byte   any_violation = (typicality<0) if !missing(typicality)

* Categorical bands: percentiles of typicality among men, WITHIN age group
* (consistent with the standardization above).
* NOTE: "Violation" (typ5==2, percentiles 11-30) is NOT the same as the continuous
* variable -violation- above (everyone below the mean, ~half of men).
* (-xtile- cannot be combined with -by-, so we use the egen version)
egen byte typ_p = xtile(typicality) if man==1, nquantiles(100) by(age_cat)

gen byte typ5 = .
replace typ5 = 1 if typ_p<=10            & man==1
replace typ5 = 2 if typ_p>10 & typ_p<=30 & man==1
replace typ5 = 3 if typ_p>30 & typ_p<=70 & man==1
replace typ5 = 4 if typ_p>70 & typ_p<=90 & man==1
replace typ5 = 5 if typ_p>90 & typ_p<.   & man==1
label define typ5 1 "Non-conforming" 2 "Violation" 3 "Conforming" ///
                  4 "Amplification" 5 "Hyperconformity", replace
label values typ5 typ5
tab typ5 if man==1


*--------------------------------------------------------------
* 2.4. EVALUATION OF THE SCORE
*--------------------------------------------------------------

* 2.4.1 Discrimination: AUC (0.5 = chance, 1 = perfect)
roctab man xb_typ if insamp==1
tabstat xb_typ [aw=anweight] if insamp==1, by(man) statistics(mean sd p10 p50 p90)

* 2.4.2 Out of sample (random halves): estimate on one half, evaluate on the other.
*       If the AUC is similar to the in-sample AUC, there is no overfitting.
* Unique sort order first, so that the random split is reproducible
* (-bysort- above may have reordered ties arbitrarily).
isid cntry idno, sort
set seed 20261118
gen byte half = (runiform()<.5) if insamp==1

quietly reg man $score_age [pw=anweight] if half==1, vce(cluster country)
predict double xb_h1 if insamp==1, xb
replace xb_h1 = xb_h1 - (_b[age_c]*age_c + _b[age_c2]*age_c2)

quietly reg man $score_age [pw=anweight] if half==0, vce(cluster country)
predict double xb_h0 if insamp==1, xb
replace xb_h0 = xb_h0 - (_b[age_c]*age_c + _b[age_c2]*age_c2)

di "AUC: estimated on half 1, evaluated on half 0"
roctab man xb_h1 if half==0
di "AUC: estimated on half 0, evaluated on half 1"
roctab man xb_h0 if half==1

* Stability of the ranking among men: correlation of the two predictions
corr xb_h1 xb_h0 if man==1
drop xb_h1 xb_h0 half

* 2.4.3 External validity: feeling masculine/feminine is NOT in the score.
*       Among men we expect a positive correlation with mascfel
*       (and negative/null with femifel).
corr zga_typ mascfel femifel [aw=anweight] if man==1
corr zga_typ mascfel femifel [aw=anweight] if man==0

* 2.4.4 Which block contributes most: cumulative R2, adding blocks in the same order.
*       All steps WITHOUT age terms, so that the increments are comparable.
*       (The increments depend on the order of the blocks.)
quietly reg man $blk_body [pw=anweight] if insamp==1, vce(cluster country)
di "Body and care hours:               R2 = " %6.4f e(r2)

quietly reg man $blk_body $blk_health [pw=anweight] if insamp==1, vce(cluster country)
di "+ health behaviours:               R2 = " %6.4f e(r2)

quietly reg man $blk_body $blk_health $blk_care [pw=anweight] if insamp==1, vce(cluster country)
di "+ health care use:                 R2 = " %6.4f e(r2)

quietly reg man $blk_body $blk_health $blk_care $blk_social [pw=anweight] if insamp==1, vce(cluster country)
di "+ sociability and media:           R2 = " %6.4f e(r2)

quietly reg man $blk_body $blk_health $blk_care $blk_social $blk_traits [pw=anweight] if insamp==1, vce(cluster country)
di "+ self-described traits:           R2 = " %6.4f e(r2)

quietly reg man $score_spec [pw=anweight] if insamp==1, vce(cluster country)
di "+ PVQ values (full score, no age): R2 = " %6.4f e(r2)

di "Memo: full model + age terms (2.3.3): R2 = " %6.4f r2_M

* 2.4.5 Age checks
* (a) zga_typ must have mean 0 and SD 1 in every age group (sanity check);
*     xb_typ (before standardizing) shows how much age the raw score carries.
tabstat zga_typ xb_typ if man==1, by(age_cat) statistics(n mean sd)

* (b) Does the score discriminate equally well at all ages?
roctab man xb_typ if insamp==1 & age_cat==1
roctab man xb_typ if insamp==1 & age_cat==2
roctab man xb_typ if insamp==1 & age_cat==3
roctab man xb_typ if insamp==1 & age_cat==4
roctab man xb_typ if insamp==1 & age_cat==5
*--------------------------------------------------------------
* 2.5. SAVE the dataset with the score, and EXPORT the sample for R
*--------------------------------------------------------------
* Both files contain ESS microdata: do NOT upload them to the repository
* (data/ is in .gitignore).

* (a) Full dataset with the score: input of 02_determinants_outcomes.do
save "$derived/ess11_score.dta", replace

* (b) Only the variables of the score, age and identifiers: input of A3_benchmark_ml.R
preserve
    keep if insamp==1
    keep cntry idno man age_c age_c2 age_cat anweight                          ///
        bmi_cat hours_help alcfreq alcbnge_2 cgtsmok dosprt_cat                ///
        eatveg_inverse etfruit_inverse                                         ///
        dshltgp dshltms trhltacu trhltacp trhltcm trhltch trhltos trhltho      ///
        trhltht trhlthy trhltmt trhltpt trhltre trhltsh                        ///
        sclmeet inprdsc sclact volunfp netusoft netustm_cat                    ///
        likrisk liklead sothnds actcomp                                        ///
        ips_becreative ips_berich ips_egalitarism ips_beadmired ips_besafe     ///
        ips_trynewthings ips_followorders ips_understandothers ips_behumble    ///
        ips_havegoodtime ips_befree ips_helpothers ips_successful              ///
        ips_seekadventures ips_behaveproperly ips_berespected ips_beloyal      ///
        ips_carenature ips_followtraditions ips_seekfun
    export delimited using "$derived/score_sample.csv", nolabel replace
restore

log close