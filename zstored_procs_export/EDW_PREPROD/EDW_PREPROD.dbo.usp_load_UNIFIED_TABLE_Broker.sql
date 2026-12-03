-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_UNIFIED_TABLE_Broker


CREATE PROCEDURE [dbo].[usp_load_UNIFIED_TABLE_Broker]
AS


/*****************************************************************************
**  Name:	dbo.[[usp_load_UNIFIED_TABLE_Broker]]
**  Desc:	This proc loads data into EDW_PREPROD.dbo.unified_table_detail_temp. 
**  It is where all the Assured source data is stored before mooving to unified_table_temp.

**  -----------------   ---------------------------------------
**   Author              Description
**	-----------------   ---------------------------------------
**	Murali Vutukuri		Initial Version.
**  Sai Ravi Bathina	Indiviual queries are created to insert data into unified detail temp table.
						The queries are seperated based on the Source System for Broker Service.
**  Mayur Rathi         CLR-73 (23-09-2024) Issue with Openbox Lloyds data due to branchcode value       
**  Parag Tambe			CLR-186 (10-Oct-2025) Backed-Out added to Rulebook Policy Status exclude list as per business advice
									
*****************************************************************************/
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF
DECLARE @vs_process_name VARCHAR(100),
@vn_last_processed_event_id BIGINT,
@vn_max_event_id BIGINT,
@vdt_process_start_datetime DATETIME,

@vdt_process_end_datetime DATETIME,
@vn_rows_processed BIGINT,
@vdt_data_datetime DATETIME,
@vs_user_message VARCHAR(8000),
@vn_error INT,
@vn_error_severity INT,
@vn_error_state INT,
@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
BEGIN TRANSACTION;


---------------------Genius,Websure,Openbox,Dragon------------------
Insert Into OFAC_Unified_Detail_Temp (
SourceSystem,
EntityDescription,
[Name],
Code ,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State] ,
Country, 
PostalCode,
PolicyStatus,
PolicyStartDate,
PolicyEndDate,
UnderwriterName, 
PolicyNumber ,
Icno,
Branch,
LOB,
Department,
PremiumAmount)
select distinct 
CONVERT(NVARCHAR(256),TRIM(mpd.policy_source)) as SourceSystem,
'Broker' as EntityDescription,
CONVERT(NVARCHAR(800),LTRIM(RTRIM(ISNULL(NULLIF(br.BRKR_LEGAL_NM,''),br.BRKR_CD)))) as [Name],
CONVERT(NVARCHAR(1000),TRIM(br.BRKR_CD))  as [Code],
CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address1 ,
CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address2,
CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address3,
CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address4,
CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address5,
'' AS CITY,
CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],
CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Country ,
CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as PostalCode,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyStatus ,
mpd.INCEPT__1 as PolicyStartDate ,
mpd.EXP__1 as PolicyEndDate ,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))  as UnderwriterName,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyNumber ,
'' as ICNO,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Branch ,
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as LOB, 
CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Department, 
rdw.PREMIUMUSD as PremiumAmount
from EDW_PREPROD.dbo.att_brkr_edw (nolock) br
inner join #mpd mpd on br.BE_ID = mpd.brkr
Left Join #rs_direct_underwriting_temp rdw on mpd.BE_ID = rdw.DIRECT_MSTR_PLCY_OID
where mpd.[policy_source] in ('GENIUS','Websure','Openbox','Dragon') 
and mpd.[BRKR_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
;

---------------------------------Websure-----------------------------

--Insert Into OFAC_Unified_Detail_Temp (
--SourceSystem,
--EntityDescription,
--[Name],
--Code ,
--Address1,
--Address2,
--Address3,
--Address4,
--Address5,
--CITY,
--[State] ,
--Country, 
--PostalCode,
--PolicyStatus,
--PolicyStartDate,
--PolicyEndDate,
--UnderwriterName, 
--PolicyNumber ,
--Icno,
--Branch,
--LOB,
--Department
--)
--select distinct
--TRIM(vmpd.policy_source) as SourceSystem,
--'Broker' as EntityDescription,
--LTRIM(RTRIM(ISNULL(NULLIF(br.BRKR_LEGAL_NM,''),br.BRKR_CD))) as [Name],
--TRIM(br.BRKR_CD) as [Code],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1 ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
--'' AS CITY,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as PostalCode ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus ,
--vmpd.INCEPT__1 as PolicyStartDate ,
--vmpd.EXP__1 as PolicyEndDate,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber,
--'' as ICNO,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as Branch,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as LOB, 
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Department
--from EDW_PREPROD.dbo.att_brkr_edw br
--left join #mpd vmpd on br.BE_ID = vmpd.brkr
--where vmpd.[policy_source] = 'WEBSURE'  and vmpd.[BRKR_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
--;

-------------------------OPENBOX---------------------------

--Insert Into OFAC_Unified_Detail_Temp (
--SourceSystem,
--EntityDescription,
--[Name],
--Code ,
--Address1,
--Address2,
--Address3,
--Address4,
--Address5,
--CITY,
--[State] ,
--Country, 
--PostalCode,
--PolicyStatus,
--PolicyStartDate,
--PolicyEndDate,
--UnderwriterName, 
--PolicyNumber ,
--Icno,
--Branch,
--LOB,
--Department,
--PremiumAmount
--)
--select distinct
--TRIM(mpd.policy_source) as SourceSystem,
--'Broker' as EntityDescription,
--TRIM(br.BRKR_LEGAL_NM) as [Name],
--TRIM(br.BRKR_CD) as [Code],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [Address1],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [Address2],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [Address3],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [Address4],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [Address5], 
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [CITY],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as [State],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Country ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as PostalCode,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as PolicyStatus,
--mpd.INCEPT__1 as PolicyStartDate ,
--mpd.EXP__1 as PolicyEndDate,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as PolicyNumber ,
--'' as ICNO,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(isnull(mpd.branch_name,mce.SunBranchCode), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as Branch, --CLR-73
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as LOB,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as Department,
--(rdw.PREMIUMUSD) as PremiumAmount
--from EDW_PREPROD.dbo.att_brkr_edw br
--left join #mpd mpd on br.BE_ID = mpd.brkr
--left join dbo.MAP_CONTRACT_EDW mce on  mpd.BRKR_CD=mce.BRKR_COMPANY_CD 
--Left Join #rs_direct_underwriting_temp rdw on mpd.BE_ID = rdw.DIRECT_MSTR_PLCY_OID
--where POLICY_SOURCE = 'OPENBOX' and mpd.[BRKR_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
--;

--------------------------DRAGON----------------------------
--Insert Into OFAC_Unified_Detail_Temp (
--SourceSystem,
--EntityDescription,
--[Name],
--Code ,
--Address1,
--Address2,
--Address3,
--Address4,
--Address5,
--CITY,
--[State] ,
--Country, 
--PostalCode,
--PolicyStatus,
--PolicyStartDate,
--PolicyEndDate,
--UnderwriterName, 
--PolicyNumber ,
--Icno,
--Branch,
--LOB,
--Department
--)
--select distinct
--TRIM(vmpd.policy_source) as SourceSystem,
--'Broker' as EntityDescription,
--TRIM(Replace(ISNULL(NULLIF(br.BRKR_LEGAL_NM,''),br.BRKR_CD), CHAR(9), ' ')) as [Name],
--TRIM(Replace(br.BRKR_CD, CHAR(9), ' ')) as Code,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address1,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address2,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address3,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Address4,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
--'' as City,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as Country,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))  as PostalCode,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as PolicyStatus ,
--vmpd.INCEPT__1 as PolicyStartDate,
--vmpd.EXP__1 as PolicyEndDate,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as UnderwriterName,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as PolicyNumber,
--'' as ICNO,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as Branch ,
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))  as LOB, 
--TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Department
--from EDW_PREPROD.dbo.att_brkr_edw br
--left join #mpd vmpd on br.BE_ID = vmpd.brkr
--where vmpd.[policy_source] = 'DRAGON'  and vmpd.[BRKR_CD] NOT IN ('-9999', 'NOOID','Not classified at this level')
--;


-------------------------------RULEBOOK---------------------------
/*WITH pd_cte_current AS (
SELECT *, 
   ROW_NUMBER() OVER (PARTITION BY QuoteReference ORDER BY LastUpdatedDate DESC) AS PartitionRowNumber 
FROM AW_SRC.rulebook.PolicyDetail
)
*/
Insert Into OFAC_Unified_Detail_Temp 
(
SourceSystem,
EntityDescription,
[Name],
Code ,
Address1,
Address2,
Address3,
Address4,
Address5,
CITY,
[State] ,
Country, 
PostalCode,
PolicyStatus,
PolicyStartDate,
PolicyEndDate,
UnderwriterName, 
PolicyNumber,
Icno,
Branch,
LOB,
Department
)
/*
SELECT DISTINCT 
'RuleBook' COLLATE SQL_Latin1_General_CP1_CI_AS as SourceSystem,
'Broker' COLLATE SQL_Latin1_General_CP1_CI_AS as EntityDescription,
TRIM(br.BRKR_LEGAL_NM) COLLATE SQL_Latin1_General_CP1_CI_AS as [Name],
TRIM('RB_'+p.BrokerCode) COLLATE SQL_Latin1_General_CP1_CI_AS as Code,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Address5,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE( br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))COLLATE SQL_Latin1_General_CP1_CI_AS  as CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) COLLATE SQL_Latin1_General_CP1_CI_AS as PostalCode,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pd.status, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
pd.Inception as PolicyStartDate,
pd.Expiry as PolicyEndDate,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(p.Underwriter, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) COLLATE SQL_Latin1_General_CP1_CI_AS as UnderwriterName,
REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(p.RecordEntryID)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','') as PolicyNumber,
'' as ICNO,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(p.Branch, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) COLLATE SQL_Latin1_General_CP1_CI_AS as Branch,
'' as LOB, 
'' as Department
FROM AW_SRC.rulebook.Policy p 
JOIN pd_cte_current pd ON pd.RecordEntryId = p.RecordEntryId AND pd.PartitionRowNumber = 1
LEFT JOIN EDW_PREPROD.dbo.ATT_BRKR_EDW AS br ON br.BRKR_CD = p.BrokerCode COLLATE Latin1_General_CI_AI
WHERE pd.status NOT IN ( 'Cancelled', 'Declined', 'Deleted Renewal','NTU')
AND pd.Expiry > GETDATE()
AND ISNULL(pd.QuoteValidUntil, '9999-12-31') > GETDATE();
*/--Change of code to below on 02/21/2025--

SELECT distinct										
    'RuleBook' COLLATE SQL_Latin1_General_CP1_CI_AS as SourceSystem,
	'Broker' COLLATE SQL_Latin1_General_CP1_CI_AS as EntityDescription,
	CONVERT(NVARCHAR(800),TRIM(br.BRKR_LEGAL_NM)) COLLATE SQL_Latin1_General_CP1_CI_AS as [Name],
	CONVERT(NVARCHAR(1000),TRIM('RB_' + br.BRKR_CD)) COLLATE SQL_Latin1_General_CP1_CI_AS as Code,
	CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Address1,
	CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Address2,
	CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Address3,
	CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Address4,
	CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Address5,
	CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))COLLATE SQL_Latin1_General_CP1_CI_AS  as CITY,
	CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as [State],
	CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as Country,
	CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(br.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE SQL_Latin1_General_CP1_CI_AS as PostalCode,
	CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(pd.[status], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyStatus,
	pd.Inception as PolicyStartDate,
	pd.Expiry as PolicyEndDate,
	CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(p.Underwriter, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) COLLATE SQL_Latin1_General_CP1_CI_AS as UnderwriterName,
	CONVERT(NVARCHAR(256),REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(p.RecordEntryID)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber,
	'' as ICNO,
	CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(p.Branch, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) COLLATE SQL_Latin1_General_CP1_CI_AS as Branch,
	'' as LOB, 
	'' as Department
from EDW_PREPROD.dbo.ATT_BRKR_EDW br (nolock)	
    left join AW_SRC.rulebook.[Policy] p (nolock) on p.BrokerCode COLLATE Latin1_General_CI_AI = br.BRKR_CD	
    left join AW_SRC.rulebook.PolicyDetail pd (nolock) on pd.RecordEntryId = p.RecordEntryId										
where pd.[status] NOT IN ( 'Cancelled', 'Declined', 'Deleted Renewal','NTU', 'Booked', 'Bound', 'Backed-Out')	--Backed-Out added to exclude list as per business advice - CLR-186										
	and (								
		(isnull(pd.[Status],'') <> 'Quoted' and pd.Expiry > GETDATE()) or							
		(isnull(pd.[Status],'') = 'Quoted' and pd.QuoteValidUntil > GETDATE())							
	)		
	and isnull(br.BRKR_CD,'') <> ''	;


---------------------------------------- Premium-----------------------------------------------------------------------
----------------------------------------All countries premium xmm600 ----------------------------------

/* we are creating the temporary table to get premium xmm600 for Australia,hongkong,Singapore,Labuan
and creating the indexes for performance tuning*/


with pph_cte1
as (select  distinct abe1.BRKR_CD,-- abe1.*,
          SUBSTRING(abe1.BRKR_CD, 4, CASE
                                    WHEN CHARINDEX('_', abe1.BRKR_CD) > 0 THEN
                                        CHARINDEX('_', abe1.BRKR_CD ) - 4
                                    ELSE
                                        1000
                                END) as broker_code_acno
    from EDW_PREPROD.dbo.att_brkr_edw (nolock) abe1
        JOIN #mpd mpd1
            ON abe1.BE_ID=mpd1.BRKR
    WHERE mpd1.policy_source = 'PREMIUM'
         )

		
INSERT INTO [dbo].[OFAC_Unified_Detail_Temp]
([SourceSystem],
[EntityDescription],
[Name],
[Code],
[Address1],
[Address2],
[Address3],
[Address4],
[Address5],
CITY,
[State],
[Country],
[PostalCode],
[PolicyStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[PolicyNumber],
[ICNo],
[Branch],
[LOB],
[Department],
PremiumAmount
)
   SELECT distinct  
    CONVERT(NVARCHAR(256),TRIM(mpd.policy_source)) as [SourceSystem],
    'Broker' as [EntityDescription],
    CONVERT(NVARCHAR(256),TRIM(abe.BRKR_LEGAL_NM)) as [Name],
    CONVERT(NVARCHAR(256),TRIM(abe.BRKR_CD)) as [Code],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))as [Address1],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address2],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address3],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address4],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address5],
	'' AS CITY,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Country],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(abe.BRKR_POSTAL_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [PostalCode],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyStatus],
    mpd.INCEPT__1 as [PolicyStartDate],
    mpd.EXP__1 as [PolicyEndDate],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [UnderwriterName],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyNumber],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(#All_Premium_xmm600_temp.acno, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ICNo],-- mce1.claimant_code_acno,clm100.claim,clm100.insref,phxmm.acno,
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Branch],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [LOB],
    CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Department],
	rdw.PREMIUMUSD as PremiumAmount
FROM EDW_PREPROD.dbo.att_brkr_edw abe
    join #mpd mpd
        on abe.BE_ID=mpd.BRKR
Left Join #rs_direct_underwriting_temp rdw on mpd.BE_ID = rdw.DIRECT_MSTR_PLCY_OID
	left join pph_cte1 abe1
       on abe.BRKR_CD = abe1.BRKR_CD
 	LEFT JOIN #All_Premium_xmm600_temp  
        ON abe1.broker_code_acno COLLATE DATABASE_DEFAULT = #All_Premium_xmm600_temp.acno COLLATE DATABASE_DEFAULT
where mpd.policy_source='PREMIUM'
 ;

-------------------TIRS------------------------

Insert Into OFAC_Unified_Detail_Temp (
SourceSystem,
EntityDescription,
[Name],
Code ,
Address1,
Address2,
Address3,
Address4,
Address5,
CITY,
[State] ,
Country, 
PostalCode,
DOB,
PolicyStatus,
PolicyStartDate,
PolicyEndDate,
UnderwriterName, 
PolicyNumber ,
Icno,
Branch,
LOB,
Department)
 select distinct		
        CONVERT(NVARCHAR(256),TRIM(c.PLCY_SRC)) as SourceSystem,
        'Broker' as EntityDescription,		
        CONVERT(NVARCHAR(800),TRIM(c.BRKR_COMPANY_NAME)) AS [Name],		
        CONVERT(NVARCHAR(1000),TRIM(c.BRKR_COMPANY_CD)) as Code,		
        CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BRKR_ADDR_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address1,		
        CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BRKR_ADDR_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address2,		
        CONVERT(NVARCHAR(4000),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BRKR_ADDR_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Address3,		
        '' as Address4, -- Not applicable as per future mapping
        '' as Address5, -- Not applicable as per future mapping	
        CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BRKR_CITY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as City,
        CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BROKER_STATE, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],		
        CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BROKER_COUNTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as Country,		
        CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.BRKR_ZIP, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as PostalCode,
        NULL AS DOB, -- Not applicable as per future mapping
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CNTRCT_STATUS_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyStatus, 
		c.INCEPT_DT as PolicyStartDate,
        c.EXP_DT as PolicyEndDate,
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CUR_UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as UnderwriterName,
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.CONTRACT_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as PolicyNumber,
        '' as ICNO,
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.SunBranchCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Branch,
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.DIV_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as LOB,
        CONVERT(NVARCHAR(256),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(c.DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Department
        from dbo.MAP_CONTRACT_EDW (nolock) c
		LEFT JOIN [WHSUSR].[RS_RI_CLAIMS] (nolock) ric ON c.[BE_ID] = ric.[CNTRCT_SEC_OID]
		LEFT JOIN [dbo].[MAP_TIRS_CLM] (nolock) t ON ric.[CLM_TXN_OID] = t.[BE_ID] 
		where 
        c.END_DATE = '9999-12-31'
        and c.BRKR_COMPANY_CD NOT IN ('-9999', 'NOOID', 'Not classified at this level')	
        and ((isnull(c.CNTRCT_STATUS_CD, '') in ('A','T','U')	
		and c.EXP_DT >= GETDATE()) or isnull(t.TIRS_CLM_STATUS_CD, '') = 'O')
        and t.END_DATE = '9999-12-31'
		;
--------------------------------------------------------------------------

SET @vn_rows_processed = ROWCOUNT_BIG();
SET @vn_last_processed_event_id = SCOPE_IDENTITY();
SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

SELECT @vdt_data_datetime = (
	SELECT sql_date
	FROM ETL.dbo.day
	WHERE today = 1
	);

/*Update etl_controller:*/
EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
@pn_rows_processed = @vn_rows_processed,
@pdt_data_datetime = @vdt_data_datetime,
@pdt_process_start_datetime = @vdt_process_start_datetime,
@pdt_process_end_datetime = @vdt_process_end_datetime,
@pn_error_number = @vn_error,
@ps_comment = NULL,
@pn_max_processed_event_id = @vn_max_event_id;

COMMIT TRANSACTION;
END TRY

BEGIN CATCH
IF @@TRANCOUNT > 0
BEGIN
ROLLBACK TRANSACTION;
END;

SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

/*Update etl_controller:*/
EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
@pn_rows_processed = @vn_rows_processed,
@pdt_process_start_datetime = @vdt_process_start_datetime,
@pdt_data_datetime = @vdt_data_datetime,
@pdt_process_end_datetime = @vdt_process_end_datetime,
@pn_error_number = @vn_error,
@ps_comment = @vs_user_message,
@pn_max_processed_event_id = @vn_max_event_id;

/*Log error in error_log table */
EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
@object_name = @vs_object_name,
@user_message = @vs_user_message,
@status = 0,
@remedy = 'Contact EDW team';

/*Raise error to SQL Agent*/
SET @vs_user_message = ERROR_MESSAGE();
SET @vn_error_severity = ERROR_SEVERITY();
SET @vn_error_state = ERROR_STATE();

RAISERROR (
	@vs_user_message,
	@vn_error_severity,
	@vn_error_state
	);
END CATCH;
