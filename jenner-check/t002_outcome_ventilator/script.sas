* starting 10/26/18;
* The outcomes should happen at least 12 hours after admittime from admission table;
* This program is about one of our outcomes, ventilator.;

LIBNAME kidney '.';

* Stand-in for the four PROC IMPORT steps: small tables with the columns the program reads;
data work.chartevents;
infile datalines dsd truncover;
input row_id subject_id hadm_id icustay_id itemid charttime :datetime20. storetime :datetime20. cgid value :$20. valuenum valueuom :$8. warning error resultstatus :$8. stopped :$8.;
format charttime storetime datetime20.;
datalines;
1,10,100,1000,720,01JAN2150:08:00:00,01JAN2150:08:05:00,1,Ventilator,1,,0,0,,
2,10,100,1000,720,01JAN2150:20:00:00,01JAN2150:20:05:00,1,Ventilator,1,,0,0,,
3,11,101,1002,223848,05JAN2150:10:00:00,05JAN2150:10:05:00,1,Ventilator,2,,0,0,,
4,12,102,1003,211,06JAN2150:11:00:00,06JAN2150:11:05:00,1,HR,88,bpm,0,0,,
5,14,104,1006,227565,08JAN2150:13:00:00,08JAN2150:13:05:00,1,Ventilator,1,,0,0,,
6,14,104,1006,211,08JAN2150:15:00:00,08JAN2150:15:05:00,1,HR,92,bpm,0,0,,
7,.,105,.,211,08JAN2150:15:00:00,08JAN2150:15:05:00,1,HR,70,bpm,0,0,,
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
14,104,1006,08JAN2150:12:00:00
;
run;

data work.d_items;
infile datalines dsd truncover;
input itemid label :$40.;
datalines;
720,Ventilator Type
223848,Ventilator Type
227565,Ventilator Mode
211,Heart Rate
;
run;

data work.admissions;
infile datalines dsd truncover;
input subject_id hadm_id hospital_expire_flag;
datalines;
10,100,0
11,101,1
12,102,0
14,104,0
;
run;


* First, remove those rows without icustay_id (some icustay_id rows = ".") ;
DATA chartevents (WHERE=(icustay_id ne .));
SET chartevents;
run;

* First, sort chartevents by subject_id & charttime, and then sort it nodupkey by subject_id;
PROC SORT data=chartevents;
BY subject_id charttime;
RUN;

proc sort data=chartevents out=x1;
by hadm_id;
run;

proc sort data=admissions out=x2;
by hadm_id;
run;

data x;
   merge x1(in=a) x2(in=b keep= subject_id hadm_id hospital_expire_flag);
   by hadm_id;
   if a;
run;

proc sort data=x;
by itemid;
run;

proc sort data=d_items out=y;
by itemid;
run;

* merge chartevents and d_items;
* select only ventilator variables for now - ventilator1 and ventialtor2;
data z;
merge x(in=a) y(in=b keep=itemid label);
by itemid;
if a and b;
if itemid IN(720 721 722 227565 227566 223848 223849);
if valuenum <> 0;
run;

proc sort data=z;
by icustay_id;
run;

proc print data=z;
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

proc sort data=x2;
by subject_id;
run;
proc sort data=x1;
by subject_id;
run;

* merge icu only with the death mark;
data icustays_hos;
merge icu(in=a) x2(in=b keep=subject_id hospital_expire_flag);
if a and b;
by subject_id;
run;

data icustays_hosp;
merge icustays_hos(in=a) x1(in=b keep=subject_id itemid charttime);
if a and b;
by subject_id;
run;

proc sort data=icustays_hosp;
by icustay_id;
run;

data ventilator(drop=row_id storetime cgid valueuom warning error resultstatus stopped);
merge z(in=a) icustays_hosp(in=b);
if a or b;
by icustay_id;
run;

data ventilator;
set ventilator;
if itemid IN (720 721 722 227565 227566 223848 223849) 
THEN ven_out = 1;
else ven_out = 0;
run;

data ventil (where=(ven_out=1));
set ventilator;
run;
proc sort data=ventil nodupkey out=ventil1 (keep=icustay_id ven_out hospital_expire_flag) ;
by icustay_id ;
run;

data ventil2 (keep=icustay_id ventilator_out);
set ventil1 (rename= (ven_out = ventilator_out));
run;

data ventilator1;
merge ventilator(in=a) ventil2(in=b);
if a and b;
by icustay_id;
if ventilator_out ne 1 THEN ventilator_out=0;
run;

proc sort data=ventilator1 nodupkey out=kidney.ventilator ;
by icustay_id;
run;

data timeintck;
set kidney.ventilator;
timediff = intck('minute', intime, charttime);
run;
