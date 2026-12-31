* starting 11/13/18;
* This program is about 2 variables for platelets;
* using 12-hr timepoint instead of 6;
* no analyses using summary measures for this predictor;

LIBNAME kidney '.';

* Stand-in for the four PROC IMPORT steps: small tables with the columns the program reads;
data work.chartevents;
infile datalines dsd truncover;
input subject_id hadm_id icustay_id itemid charttime :datetime20. value :$12. valuenum;
format charttime datetime20.;
datalines;
10,100,1000,828,01JAN2150:08:00:00,150,150
10,100,1000,828,01JAN2150:12:00:00,140,140
10,100,1000,828,02JAN2150:12:00:00,120,120
11,101,1002,227457,05JAN2150:10:00:00,210,210
11,101,1002,227457,05JAN2150:11:00:00,200,200
12,102,1003,828,06JAN2150:11:00:00,95,95
12,102,1003,211,06JAN2150:11:30:00,88,88
13,103,.,828,07JAN2150:11:00:00,95,95
;
run;

data work.icustays;
infile datalines dsd truncover;
input subject_id hadm_id icustay_id intime :datetime20.;
format intime datetime20.;
datalines;
10,100,1000,01JAN2150:07:00:00
11,101,1002,05JAN2150:09:00:00
12,102,1003,06JAN2150:10:00:00
;
run;

data work.d_items;
infile datalines dsd truncover;
input itemid label :$40.;
datalines;
828,Platelets
227457,Platelet Count
211,Heart Rate
;
run;

data work.admissions;
infile datalines dsd truncover;
input subject_id hadm_id hospital_expire_flag has_chartevents_data;
datalines;
10,100,0,1
11,101,1,1
12,102,0,1
13,103,0,0
;
run;

* First, remove those rows without icustay_id (some icustay_id rows = ".") ;
DATA chartevents (WHERE=(icustay_id ne .));
SET chartevents;
run;

data admissions (where=(has_chartevents_data = 1));
set admissions;
run;


* Sort chartevents by hadm_id ;

proc sort data=chartevents out=x1;
by hadm_id;
run;
* Sort admissions by hadm_id ;
proc sort data=admissions out=x2;
by hadm_id;
run;

* Merge chartevents and admissions using subject_id;
data x;
   merge x1(in=a) x2(in=b keep=subject_id hadm_id hospital_expire_flag);
   by hadm_id;
   if a;
run;

proc sort data=x;
by itemid;
run;
proc sort data=d_items out=y;
by itemid;
run;

* Merge chartevents+admissions with d_items ;
* Select only the arterial, systolic blood pressure ;
data z;
merge x(in=a) y(in=b keep=itemid label);
by itemid;
if a and b;
if itemid IN (828 227457);
if value <> 0;
run;

proc freq data=z;
table itemid;
run;

proc sort data=z;
by icustay_id;
run;

proc sort data=z nodupkey out=zz;
by icustay_id;
run;

* icustay table;
data icustays (keep=subject_id hadm_id icustay_id intime);
set icustays;
run;

proc sort data= icustays;
by subject_id;
run;

proc sort data=icustays nodupkey out=icu;
by subject_id;
run; 

proc sort data=icu;
by icustay_id;
run;

data timeintck (keep=subject_id itemid icustay_id intime charttime timediff valuenum value hospital_expire_flag);
merge icu(in=a) z(in=b);
by icustay_id;
if a and b;
timediff = intck('minute', intime, charttime);
run;

proc freq data=timeintck;
table itemid;
run;

DATA lessthansix (where= (valuenum ne .));
SET timeintck;
BY icustay_id;
ARRAY t{*} timediff;
IF timediff < 720
THEN OUTPUT;
RUN;

proc sort data=lessthansix nodupkey out=lessthan6;
by icustay_id;
run;

* over 6 hours;
DATA oversix(where = (valuenum ne .));
SET timeintck;
BY icustay_id;
ARRAY t{*} timediff;
IF timediff >= 720
THEN OUTPUT;
RUN;

proc transpose data=lessthansix (keep=icustay_id valuenum)
out=timeintck_w
name=platelets
prefix=pt;
by icustay_id;
run;

* Let us look at the observations before 6 hours (720 minutes);
DATA before6;
SET lessthansix;
ARRAY t{*} timediff;
DO i=1 to dim(t) WHILE (timediff le 720);
OUTPUT;
END;
RUN;

DATA before6;
SET before6;
BY icustay_id;
current = LAST.icustay_id;
first = FIRST.icustay_id;
RUN;

DATA before6test (keep=icustay_id firstval first pt_currentval current);
SET before6;
IF first = 1 THEN DO firstval = valuenum;
END;
IF current=1 THEN DO pt_currentval = valuenum;
END;
RUN;

DATA firstvals(keep=icustay_id firstval first);
SET before6test;
run;
DATA firstval(WHERE=(first ne 0));
SET firstvals;
RUN;

DATA currentvals(keep=icustay_id pt_currentval current);
SET before6test;
run;
DATA currentval(WHERE=(current ne 0));
SET currentvals;
run;

data kidney.pt_allcv (drop=current);
set currentval;
run;
