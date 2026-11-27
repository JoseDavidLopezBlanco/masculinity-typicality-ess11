*==============================================================
* 00_master.do
*
* Project : Determinants and consequences of violating/amplifying
*           gender-typical behaviours (masculinity typicality)
* Purpose : Runs the whole analysis in order. Sets the paths ONCE.
* Data    : European Social Survey, Round 11 (edition 4.2)
* Stata   : version 18
* R       : A3_benchmark_ml.R is run separately (see its header)
*==============================================================

clear all
set more off
version 18.0

* >>> EDIT THIS LINE ONLY: root folder of the replication package <<<
global root "C:\Users\Lenovo\OneDrive\Sociology of Gender"

global data    "$root/data/raw"
global derived "$root/data/derived"
global out     "$root/results"
global logs    "$root/logs"
global code    "$root/code"

capture mkdir "$derived"
capture mkdir "$out"
capture mkdir "$logs"
cd "$root"



*--------------------------------------------------------------
* Run order
*--------------------------------------------------------------
* 01 builds the score and leaves the data in memory: A2 needs it, so A2 runs
*    right after 01 (before anything that loads another dataset).
do "$code/01_masculinity_score.do"
do "$code/A2_robustness_lasso.do"
do "$code/A1_appendix_montenegro.do"

do "$code/02_determinants_outcomes.do"
do "$code/03_descriptives.do"