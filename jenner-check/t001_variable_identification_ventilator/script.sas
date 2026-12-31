* 10/05/18;
LIBNAME kidney '.';

* Stand-in for the PROC IMPORT of chartevents_kidney.csv and d_items.csv: a few rows with the same columns;
data work.chartevents;
infile datalines dsd truncover;
input subject_id hadm_id icustay_id itemid charttime :datetime20. value :$20. valuenum;
format charttime datetime20.;
datalines;
10,100,1000,720,01JAN2150:08:00:00,Ventilator,1
10,100,1000,720,01JAN2150:20:00:00,Ventilator,1
10,100,1001,721,03JAN2150:09:00:00,Ventilator,2
11,101,1002,223848,05JAN2150:10:00:00,Ventilator,1
12,102,1003,226814,06JAN2150:11:00:00,Intubated,1
12,102,1004,226814,09JAN2150:11:00:00,Intubated,1
13,103,1005,211,07JAN2150:12:00:00,HR,88
14,104,1006,227565,08JAN2150:13:00:00,Ventilator,1
;
run;

data work.items;
infile datalines dsd truncover;
input itemid label :$40.;
datalines;
720,Ventilator Type
721,Ventilator Mode
722,Ventilator No.
223848,Ventilator Type
227565,Ventilator Mode
226814,Intubation Status
211,Heart Rate
;
run;

** ventilator;
data items_ventilator;
   set items;
   if index(upcase(label),upcase("ventilator"))>0;
run;

proc freq data = chartevents (where = (itemid IN (720, 721, 722, 3681, 3689, 
227565, 227566, 223848, 223849, 13977)));
table itemid;
run;
* have observations: 720, 721, 722, 227565, 227566, 223848, 223849;
* 3681, 3689, 13977 have no observations;

DATA sub_ventilator (WHERE=(itemid IN (720, 721, 722, 227565, 227566, 223848, 223849)));
SET chartevents;
RUN;
PROC SORT DATA=sub_ventilator;
BY icustay_id charttime;
RUN;
PROC SORT DATA=sub_ventilator NODUPKEY out=sub_ventilator1;
BY icustay_id;
RUN;
PROC SORT DATA=sub_ventilator1;
by subject_id;
* a subject_id can have multiple icustay_id;
proc print data=sub_ventilator1;
run;
* 120 rows;
PROC SORT DATA=sub_ventilator1 nodupkey out=sub_Ventilator2;
BY subject_id;
RUN;
* 111 rows - 9 dupe rows were deleted;


** intubation;
data items_intubation;
   set items;
   if index(upcase(label),upcase("intubation"))>0;
run;

data sub_intubation (where=(itemid=226814));
set chartevents; run;
proc sort data=sub_intubation;
by subject_id icustay_id charttime; run;
proc sort data=sub_intubation nodupkey out=sub_intubation1;
by subject_id; run;
* 31 rows;
