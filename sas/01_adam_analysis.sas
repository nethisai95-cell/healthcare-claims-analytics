/* Healthcare Claims Analytics — SAS version
   Synthetic data only. No real patient data.
   Run in a licensed SAS environment after editing the LIBNAME path
   to point at the folder holding the CSV files in data/.

   This program mirrors sql/02_create_adam_like.sql and
   sql/03_tlf_summary.sql exactly. It does not add new variables.
*/

/* Edit this path before running. */
libname proj "C:\projects\healthcare-claims-analytics\data";

/* Import the synthetic CSV files. */
proc import datafile="C:\projects\healthcare-claims-analytics\data\sample_subjects.csv"
    out=proj.dm dbms=csv replace;
    getnames=yes;
run;

proc import datafile="C:\projects\healthcare-claims-analytics\data\sample_claims.csv"
    out=proj.ce dbms=csv replace;
    getnames=yes;
run;

/* ADSL: one row per subject.
   NCLAIMS, TOTCLAIM, TOTPAID, PAIDRATIO as defined in the SQL version. */
proc sql;
    create table proj.adsl as
    select
        d.usubjid,
        d.age,
        d.agegr1,
        d.sex,
        d.enrol_date,
        count(c.claim_id) as nclaims,
        coalesce(sum(c.claim_amt), 0) as totclaim,
        coalesce(sum(c.paid_amt), 0) as totpaid,
        case
            when coalesce(sum(c.claim_amt), 0) > 0
            then round(coalesce(sum(c.paid_amt), 0) / sum(c.claim_amt), 0.0001)
            else .
        end as paidratio
    from proj.dm as d
    left join proj.ce as c
        on c.usubjid = d.usubjid
    group by d.usubjid, d.age, d.agegr1, d.sex, d.enrol_date;
quit;

/* ADCE: one row per claim.
   DAYSFROMENROL, PAIDRATIO, HIGHCOSTFL as defined in the SQL version. */
proc sql;
    create table proj.adce as
    select
        c.claim_id,
        c.usubjid,
        d.agegr1,
        d.sex,
        c.claim_date,
        d.enrol_date,
        c.claim_date - d.enrol_date as daysfromenrol,
        c.diag_group,
        c.proc_group,
        c.claim_amt,
        c.paid_amt,
        case
            when c.claim_amt > 0 then round(c.paid_amt / c.claim_amt, 0.0001)
            else .
        end as paidratio,
        case when c.claim_amt >= 1000 then 'Y' else 'N' end as highcostfl
    from proj.ce as c
    inner join proj.dm as d
        on d.usubjid = c.usubjid;
quit;

/* Table 1: Subjects by age group and sex. */
proc freq data=proj.adsl;
    tables agegr1 * sex / nopercent nocum;
    title "Table 1: Subjects by age group and sex";
run;

/* Table 2: Claims and amounts by diagnosis group. */
proc means data=proj.adce sum mean noprint;
    class diag_group;
    var claim_amt paid_amt;
    output out=proj.t2 sum=total_claimed total_paid;
    title "Table 2: Claims and amounts by diagnosis group";
run;

proc print data=proj.t2;
run;

/* Table 3: Paid ratio by age group. */
proc means data=proj.adsl sum noprint;
    class agegr1;
    var totclaim totpaid nclaims;
    output out=proj.t3 sum=total_claimed total_paid total_claims;
    title "Table 3: Paid ratio by age group";
run;

proc print data=proj.t3;
run;
