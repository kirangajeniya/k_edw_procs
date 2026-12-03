-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_claims_metrics


CREATE PROCEDURE dbo.usp_claims_metrics 

@strAccdate varchar(15),
@strFxdate varchar(15),
@strBranch varchar(2000),
@strDepart varchar(2000)

as

SET NOCOUNT ON;

declare @dtAccdate datetime;
declare @dtFxdate datetime;
declare @dtDefaultdt datetime='01-jan-1900';
declare @dtLatestclose datetime;
declare @dtCurrent datetime;
declare @xmlBranch XML;
declare @xmlDepart XML;

select @dtLatestclose=max(convert(Datetime, replace(reportingmonth + '01', '/', ''), 112)) from EDW_PREPROD.dbo.LOOKUP_MONTH_END where closedate < getdate()
select @dtCurrent= min(convert(Datetime, replace(reportingmonth + '01', '/', ''), 112)) from EDW_PREPROD.dbo.LOOKUP_MONTH_END where closedate >= getdate()

select
@dtAccdate=
case @strAccdate
when 'Latest Closed' then @dtLatestclose
when 'Current' then @dtCurrent
else case when isdate(@strAccdate)=1 then @strAccdate else @dtCurrent end
end;

select
@dtFxdate=
case @strFxdate
when 'Latest Closed' then @dtLatestclose
when 'Current' then @dtCurrent
else case when isdate(@strFxdate)=1 then @strFxdate else @dtCurrent end
end;

--split comma separated branch list
SET @xmlBranch = cast(('<A>'+replace(@strBranch,',' ,'</A><A>')+'</A>') AS XML)

--split comma separated department list
SET @xmlDepart = cast(('<A>'+replace(replace(@strDepart,'&','&amp;'),',' ,'</A><A>')+'</A>') AS XML)


select  
@strAccdate as strAccdate,
@strFxdate as strFxdate,
@strBranch as strBranch,
@strDepart as strDept,
@dtAccdate as dtAccdate,
@dtFxdate as dtFxdate,
@dtDefaultdt as dtDefaultdt,
@dtLatestclose as dtLatestclose,
@dtCurrent as dtCurrent,
MAP_CLM.CLM_MSTR_REF AS Claim_Master_Reference, 
coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) AS Advised_Date, 
isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) AS Claim_Closed_Date, 
MAP_CLM.ATTCH_DT AS Attachment_Date,
mpd.plcy_nbr as policy_number,
mpd.BRANCH_NAME AS Branch_Name, 
mpd.PLCY_PROD_DEPT_NAME AS Product_Department_Name,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
DATEDIFF(d, coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT),MAP_CLM.ATTCH_DT) 
else 0 end
as days_between_advised_and_attached,

case when (isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) > DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  or 
 isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) = @dtDefaultdt)
  and coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) <= DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  and DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)<=map_time.period
then sum(RS_Direct_Claims.CLM_PD_USD) else 0 end 
as paid_usd,

case when (isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) > DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  or 
 isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) = @dtDefaultdt)
  and coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) <= DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  and DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)<=map_time.period
then sum(RS_Direct_Claims.CLM_RES_ORIG * roe.exchange_rate) else 0 end 
as reserve_usd,

sum(
case when DATEADD(month, DATEDIFF(month, 0, isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt)), 0)=map_time.period
then RS_Direct_Claims.CLM_ALAE_PD_USD else 0 end
) AS Gross_ALAE_Paid_USD,

sum(
case when DATEADD(month, DATEDIFF(month, 0, isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt)), 0)=map_time.period
then RS_Direct_Claims.CLM_IND_PD_USD else 0 end
) AS Gross_Indemnity_Paid_USD,

DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0) as claim_reporting_date,


case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then

case when DATEADD(month, DATEDIFF(month, 0, isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt)), 0) = map_time.period 
then datediff(day,coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT),MAP_CLM.CLAIM_CLOSED_DATE) + 1
else 0 end 
else 0 end 
as days_to_close,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then

case when (isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) >= map_time.period 
  or isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) = @dtDefaultdt)
  and 
  coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) < map_time.period
then 1 else 0 end 

else 0 end
as pending_at_start,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then

case when (isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) > DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  or 
 isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) = @dtDefaultdt)
  and coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) <= DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
  
then 1 else 0 end 

else 0 end
as pending_at_end,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
case when DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0) = map_time.period then 1 else 0 end 
else 0 end
as opened_in_month,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
case when DATEADD(month, DATEDIFF(month, 0, isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt)), 0) = map_time.period then 1 else 0 end 
else 0 end 
as closed_in_month,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
case when DATEADD(month, DATEDIFF(month, 0, MAP_CLM.ATTCH_DT), 0) = map_time.period then 1 else 0 end 
else 0 end 
as registered_in_month,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
case when DATEADD(month, DATEDIFF(month, 0, MAP_CLM.ATTCH_DT), 0) = map_time.period and DATEDIFF(d, coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT),MAP_CLM.ATTCH_DT) <= 30 then 1 else 0 end 
else 0 end
as registered_in_month_lt_30,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then
case when DATEADD(month, DATEDIFF(month, 0, MAP_CLM.ATTCH_DT), 0) = map_time.period and DATEDIFF(d, coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT),MAP_CLM.ATTCH_DT) > 30 then 1 else 0 end 
else 0 end
as registered_in_month_gt_30,

case when row_number() over (partition by MAP_CLM.CLM_MSTR_REF, mpd.plcy_nbr,map_time.period order by DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)) =1 then

case when (DATEADD(month, DATEDIFF(month, 0, isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt)), 0) > map_time.period 
or isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) =@dtDefaultdt )
and coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) <= DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1) 
then 
datediff(day,coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT),DATEADD(month, ((YEAR(map_time.period) - 1900) * 12) + MONTH(map_time.period), -1)) + 1
else 0 end 
else 0 end 
as days_open

,map_time.period
,CONVERT(VARCHAR(7),map_time.period, 111) AS period_YYYYMM
from 
EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM 
LEFT OUTER JOIN 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd on MAP_CLM.MSTR_PLCY_PARENT = mpd.BE_ID
LEFT OUTER JOIN 
EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims on MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
LEFT OUTER JOIN
EDW_PREPROD.dbo.MAP_TIME MAP_TIME_REPORTINGDATE on RS_Direct_Claims.REPORTING_DAY__OID = MAP_TIME_REPORTINGDATE.BE_ID
LEFT OUTER JOIN
EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIGINAL_CURRENCY on RS_Direct_Claims.ORIG_ORIG_CURR_OID = MAP_ORIGINAL_CURRENCY.BE_ID and  MAP_ORIGINAL_CURRENCY.START_DATE <= getdate() and MAP_ORIGINAL_CURRENCY.END_DATE > getdate()
LEFT OUTER JOIN 
edw_preprod.dbo.EDW_TIRS_ROE roe on MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD=roe.tirs_currency_code and roe.K1PERIOD_OF_TIME=@dtFxdate
CROSS APPLY
(select K1PERIOD_OF_TIME period from edw_preprod.dbo.map_time where day_of_month_code='1' and K1PERIOD_OF_TIME between DATEADD(year, -1, @dtAccdate) and @dtAccdate) as map_time
where
MAP_CLM.CLM_MSTR_REF <>'Not classified at this level'
--and mpd.BRANCH_NAME='AWAC London Lloyds'
and mpd.BRANCH_NAME in (SELECT A.value('.', 'varchar(2000)') FROM @xmlBranch.nodes('A') AS FN(A)) 
and mpd.PLCY_PROD_DEPT_NAME in (SELECT A.value('.', 'varchar(2000)') FROM @xmlDepart.nodes('A') AS FN(A))
group by
MAP_CLM.CLM_MSTR_REF --AS Claim_Master_Reference
,coalesce(MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT) --AS Advised_Date
,isnull(MAP_CLM.CLAIM_CLOSED_DATE,@dtDefaultdt) --AS Claim_Closed_Date 
,MAP_CLM.ATTCH_DT --AS Attachment_Date
,mpd.plcy_nbr --as policy_number
,mpd.BRANCH_NAME --AS Branch_Name 
,mpd.PLCY_PROD_DEPT_NAME --AS Product_Department_Name
,DATEADD(month, DATEDIFF(month, 0, coalesce(MAP_TIME_REPORTINGDATE.K2PERIOD_OF_TIME,MAP_CLM.ADVSD_DT,MAP_CLM.ATTCH_DT)), 0)--as claim reporting date
,map_time.period
,MAP_CLM.CLAIM_CLOSED_DATE
,CONVERT(VARCHAR(7),map_time.period, 111)

