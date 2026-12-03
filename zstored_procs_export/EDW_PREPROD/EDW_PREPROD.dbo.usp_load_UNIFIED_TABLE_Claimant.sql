-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_UNIFIED_TABLE_Claimant


CREATE  PROCEDURE [dbo].[usp_load_UNIFIED_TABLE_Claimant]
AS

/*****************************************************************************
**  Name:	dbo.[usp_load_UNIFIED_TABLE_Claimant]
**  Desc:	This proc loads data into EDW_PREPROD.dbo.unified_table_detail_temp. 
**  It is where all the Claimant source data is stored before moving to unified_table_temp.

**  -----------------   ---------------------------------------
**   Author              Description
**	-----------------   ---------------------------------------
**	Murali Vutukuri		Initial Version.
**  Sai Ravi Bathina	Indiviual queries are created to insert data into unified detail temp table.
						The queries are seperated based on the Source System for Claimant Service.
**  Mayur Rathi         CLR-71 (01-09-2024) VIPR Company Code trim to 120 characters
**  Mayur Rathi         CLR-73 (23-09-2024) Issue with Openbox Lloyds data due to branchcode value       						
									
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
------------------------Genius-------------------------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct
TRIM(M.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
------M.[CLMT_LGL_NAME] as [Name],
TRIM(M.[CLMT_LGL_NAME])  as [Name],
TRIM(M.[CLMT_CODE]) as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',', ' ')) AS Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
M.BIRTH_DATE as [DOB], --TRIM(convert(varchar, M.BIRTH_DATE, 23)))
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
MPD.INCEPT__1 as PolicyStartDate,
MPD.EXP__1 as PolicyEndDate,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(MPD.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(M.[CLM_MSTR_REF]) as [ClaimReferenceNumber],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.Branch_name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
R2.PREMIUMUSD as [PremiumAmount],
R1.CLM_PD_ORIG as [TotalPaid],
YEAR(M.ATTCH_DT) as YearOfAccount,
trim(M.LOSS_AREA_NAME) as [LocationofLossCountry],
M.DT_LOSS_FROM as [DateOfLossFrom]
from #mce M 
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on M.BE_ID=R1.CLM_SECT_OID
left join #MPD1 MPD on R1.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
left join #RS_DIRECT_UNDERWRITING_TEMP R2 on MPD.BE_ID =R2.DIRECT_MSTR_PLCY_OID
where M.claim_source = 'GENIUS';

-------------------------Websure---------------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct
TRIM(M.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
TRIM(M.[CLMT_LGL_NAME])  as [Name],
TRIM(M.[CLMT_CODE]) as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
M.BIRTH_DATE as [DOB],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(VMPD.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
 VMPD.INCEPT__1 as PolicyStartDate,
VMPD.EXP__1 as PolicyEndDate,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(VMPD.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(VMPD.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(M.[CLM_MSTR_REF]) as [ClaimReferenceNumber],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vmpd.Branch_Name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
R2.PREMIUMUSD as [PremiumAmount],
R1.CLM_PD_ORIG as [TotalPaid],
YEAR(M.ATTCH_DT) as YearOfAccount,
TRIM(M.LOSS_AREA_NAME) as [LocationofLossCountry],
M.DT_LOSS_FROM as [DateOfLossFrom]
from #mce M 
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on M.BE_ID=R1.CLM_SECT_OID
left join #MPD1  VMPD on R1.DIRECT_MSTR_PLCY_OID = VMPD.BE_ID
left join #RS_DIRECT_UNDERWRITING_TEMP R2 on VMPD.BE_ID =R2.DIRECT_MSTR_PLCY_OID
where  M.claim_source = 'WEBSURE';


--------------------------OpenBox-------------------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct 
TRIM(M.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
TRIM(M.[CLMT_LGL_NAME])  as [Name],
TRIM(M.[CLMT_CODE]) as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
M.BIRTH_DATE as [DOB],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
MPD.INCEPT__1 as PolicyStartDate,
MPD.EXP__1 as PolicyEndDate ,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(MPD.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(M.[CLM_MSTR_REF]) as [ClaimReferenceNumber],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.Branch_Name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch, --CLR-73
R2.PREMIUMUSD as [PremiumAmount],
R1.CLM_PD_ORIG as [TotalPaid],
YEAR(M.ATTCH_DT) as YearOfAccount,
TRIM(M.LOSS_AREA_NAME) as [LocationofLossCountry],
M.DT_LOSS_FROM as [DateOfLossFrom]
from #mce M
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on M.BE_ID=R1.CLM_SECT_OID
left join #MPD1  MPD on R1.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
left join #RS_DIRECT_UNDERWRITING_TEMP R2 on MPD.BE_ID =R2.DIRECT_MSTR_PLCY_OID
where  M.claim_source =  'OPENBOX';
------------------------------EBAO----------------------------


Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct 
TRIM(M.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
TRIM(M.[CLMT_LGL_NAME])  as [Name],
'EBAO_'+REPLACE(LTRIM(RTRIM(M.CLMT_LGL_NAME)),' ','') as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
M.BIRTH_DATE as [DOB],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
MPD.INCEPT__1 as PolicyStartDate,
MPD.EXP__1 as PolicyEndDate ,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(MPD.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.MSTR_PLCY_PARENT, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(M.[CLM_MSTR_REF]) as [ClaimReferenceNumber],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.Branch_Name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
NULLIF('','') as [PremiumAmount],
R1.CLM_PD_ORIG as [TotalPaid],
YEAR(M.ATTCH_DT) as YearOfAccount,
M.LOSS_AREA_NAME as [LocationofLossCountry],
M.DT_LOSS_FROM as [DateOfLossFrom]
from #mce M
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on M.BE_ID=R1.CLM_SECT_OID
left join #MPD1  MPD on R1.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
where M.claim_source = 'EBAO'
;

--------------------IVOS--------------------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct 
TRIM(M.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
TRIM(M.[CLMT_LGL_NAME])  as [Name],
TRIM(M.[CLMT_CODE]) as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
M.BIRTH_DATE as [DOB],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(VMPC.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
VMPC.INCEPT__1 as PolicyStartDate,
VMPC.EXP__1 as PolicyEndDate ,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(M.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(VMPC.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(VMPC.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(M.CLM_MSTR_REF) as [ClaimReferenceNumber],--- CLM_MSTR_REF column not exist in vw_MAP_POLICY_CLAIM but it exist in MAP_CLM_EDW
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(VMPC.Branch_Name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
NULLIF('','') as [PremiumAmount],
R1.CLM_PD_ORIG as [TotalPaid],
YEAR(M.ATTCH_DT) as YearOfAccount,
trim(M.LOSS_AREA_NAME) as [LocationofLossCountry],
M.DT_LOSS_FROM as [DateOfLossFrom]
from #mce M
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on M.BE_ID=R1.CLM_SECT_OID
left join EDW_PREPROD.dbo.vw_MAP_POLICY_CLAIM  VMPC on VMPC.BE_ID = R1.DIRECT_MSTR_PLCY_OID
where  M.claim_source = 'IVOS'
;

------------------Premium---------
with pph_cte1
as 
(select mce1.*,
           SUBSTRING(mce1.CLMT_CODE, 4, LEN(mce1.CLMT_CODE) - 4) as claimant_code_acno,R2.PREMIUMUSD,R1.CLM_PD_ORIG,
		   mpd1.PLCY_STAT_NAME,mpd1.UW_NAME,mpd1.PLCY_NBR,A.BE_NAME,APE.INCEPT__1,APE.EXP__1,mpd1.Branch_Name
    from #mce mce1	
left join EDW_PREPROD.whsusr.RS_DIRECT_CLAIM R1 on mce1.BE_ID = R1.CLM_SECT_OID
left join EDW_PREPROD.dbo.ATT_CLAIM_PAYMENT_AUTHORI_EDW A on A.BE_ID = R1.CLAIM_PAYMENT_AUTH_OID
left join EDW_PREPROD.dbo.ATT_PLCY_EDW APE on mce1.BE_ID = APE.BE_ID
        left JOIN #MPD1 mpd1
            ON mce1.MSTR_PLCY_PARENT = mpd1.BE_ID
left join #RS_DIRECT_UNDERWRITING_TEMP R2 on mpd1.BE_ID = R2.DIRECT_MSTR_PLCY_OID
   where   mce1.claim_source = 'PREMIUM'
   )
   Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Icno,
PremiumAmount,
Branch,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
Select distinct 
TRIM(cte1.claim_source) as SourceSystem,
'Claimant' as EntityDescription,
TRIM(cte1.CLMT_LGL_NAME)  as [Name],
TRIM(cte1.[CLMT_CODE]) as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLMT_ADDR_LINE1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLMT_ADDR_LINE2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLMT_ADDR_LINE3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address3,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLMT_ADDR_LINE4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address4,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLMT_ADDR_LINE5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address5,
'' as city,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.[CLMT_DOM_ST_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.[CLMT_DOM_CTRY_NM], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.[CLMT_POST_CD], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
cte1.BIRTH_DATE as [DOB],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
cte1.INCEPT__1 as PolicyStartDate,
cte1.EXP__1 as PolicyEndDate,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.BE_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimpaymentAuthorizerName],
TRIM(cte1.UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.PLCY_NBR , CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,
TRIM(cte1.CLM_MSTR_REF) as [ClaimReferenceNumber],
TRIM(xmm600.icno) as ICNO,
cte1.PREMIUMUSD as [PremiumAmount],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(cte1.Branch_Name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
cte1.CLM_PD_ORIG as [TotalPaid],
YEAR(cte1.ATTCH_DT)  as YearOfAccount,
trim(cte1.LOSS_AREA_NAME) as [LocationofLossCountry],
cte1.DT_LOSS_FROM as [DateOfLossFrom]
from  pph_cte1 cte1  
	left join #All_Premium_clm100_temp  clm100 
		on cte1.claimant_code_acno COLLATE DATABASE_DEFAULT=clm100.claim COLLATE DATABASE_DEFAULT
	LEFT JOIN #All_Premium_xmm600_temp  xmm600
        ON clm100.insref COLLATE DATABASE_DEFAULT = xmm600.acno COLLATE DATABASE_DEFAULT
		;

------------------------TIRS----------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
City,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom,
ICNO
)
select distinct
'TIRS' as SourceSystem,
'Claimant' as EntityDescription,
TRIM(CASE WHEN mtc.CLMT = 'INSURED' THEN INSRD ELSE mtc.CLMT END) as [Name],
'TIRS_' + REPLACE(LTRIM(RTRIM(CASE WHEN mtc.CLMT = 'INSURED' THEN INSRD ELSE mtc.CLMT END)),' ','') as [Code],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.LOC,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address1,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.CNTY_NAME,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Address2,
('') as Address3,
('') as Address4,
('') as Address5,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.city,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS CITY,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.STT_NAME,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as [State],
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.CTRY_NAME,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) as Country,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(Replace(mtc.ZIP,'Not classified at this level',''), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')) AS Postalcode,
'' as DOB,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(tm.status_flg, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mtc.TIRS_CLM_STATUS_CD_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimStatus],
mce.INCEPT_DT  as PolicyStartDate,
mce.EXP_DT as PolicyEndDate ,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(S.full_name, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as [ClaimsHandler],
'' as ClaimPaymentAuthorizerName,
TRIM(mce.CUR_UW_NAME) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(tm.trty_ref_old, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Policynumber,-- extracting from EDW_PREPROD.lloyds.tirs_claims. Need join condition,
TRIM(L.CedingClaimRef) as [ClaimReferenceNumber],
REPLACE(REPLACE(REPLACE(REPLACE(mce.SunBranchCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','') as Branch,
NULL as [PremiumAmount],
R1.CLAIM_TOTAL_PAID as [TotalPaid],
YEAR(RS.YearofAccount)  as YearOfAccount,
trim(X.desc_txt) as [LocationofLossCountry],
L.LossDate as [DateOfLossFrom],
mtc.TIRS_CLM_CD as ICNO
from EDW_PREPROD.dbo.MAP_TIRS_CLM mtc
left join EDW_PREPROD.WHSUSR.RS_RI_Claims R1 on mtc.BE_ID=R1.CLM_TXN_OID
left join EDW_PREPROD.dbo.MAP_CONTRACT_edw mce on R1.[CNTRCT_SEC_OID]=mce.[BE_ID]
left join EDW_PREPROD.dbo.LOOKUP_TIRS_DIARY L on mtc.CEDNG_REF_NBR =L.CedingClaimRef
left join EDW_PREPROD.dbo.RS_TIRS_CURRENCY_REVAL RS on mtc.BE_ID = RS.contract_nbr
left join  SRC_TIRS_DB.dbo.claim c on Convert(varchar(800),mtc.TIRS_CLM_CD)=Convert(varchar(800),c.clm_key)
--left join SRC_TIRS_DB.dbo.xrf_prod_branches xpd on c.payee_br_key= xpd.prod_br_key
left join SRC_TIRS_DB.dbo.xrf_country X on c.country_cd= X.country_cd
left join SRC_TIRS_DB.dbo.[trty_section] ts on c.section_key=ts.section_key
left join SRC_TIRS_DB.dbo.sec_users S on c.examiner = S.employee_key 
left join SRC_TIRS_DB.dbo.trty_master tm on ts.section_key=tm.trty_key
where COALESCE(mtc.TIRS_CLM_STATUS_CD_NAME, 'Closed') <> 'Closed'
AND mtc.CLMT IS NOT NULL
AND mtc.CLMT != 'Not classified at this level'
AND mtc.CLMT != ''
AND TRY_CONVERT(int, mtc.CLMT) IS NULL
AND mtc.CLMT NOT LIKE '%UNKNOWN%'
;

------------------------VIPR----------------------

Insert into dbo.unified_table_detail_temp 
(
SourceSystem,
EntityDescription,
[Name],
Code,
Address1,
Address2,
Address3,
Address4,
Address5,
CITY,
[State],
Country,
PostalCode,
DOB,
PolicyStatus,
ClaimStatus,
PolicyStartDate,
PolicyEndDate,
ClaimsHandler,
ClaimPaymentAuthorizerName,
UnderwriterName,
PolicyNumber,
ClaimReferenceNumber,
Branch,
PremiumAmount,
TotalPaid,
YearOfAccount,
LocationOfLossCountry,
DateOfLossFrom
)
select distinct
'VIPR' As SourceSystem,
'Claimant' as EntityDescription,
--TRIM(vbl.Claimant_Name)  as [Name],
isnull(vbl.Claimant_Name,'')  as [Name],
CAST('VIPR_' + REPLACE(LTRIM(RTRIM(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(Replace(Replace(Replace(vbl.Claimant_Name,'ï¿½','A'),
		'ï¿½','e'),'ï¿½','o'),'ï¿½', 'AE'), ':', ''), '@', ''), '+', ''), '#', ''), '%', ''),--
        '\', ''), '!', ''), '=', ''), 'ï¿½', ''), 'ï¿½', ''), 'â€', ''), '*', ''), '{', ''), '}', ''),--
        ']', ''), '[', ''), 'ï¿½', ''), 'ï¿½'  COLLATE Latin1_general_CI_AS, 'D'), 'ï¿½', 'oe'), 'ï¿½', ''), 'ï¿½', ''), 'ï¿½', ''), '<', ''),
        '>', ''), ';', ' '), '''', ' '), CHAR(145), ' '), CHAR(146), ' '), '?', ' '), '`', ' '), '"', ' '), '-', ' '),
        '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''),
        CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')
        )), ' ', '_') COLLATE SQL_Latin1_General_CP1253_CI_AI as varchar(120)) as Code,	 -- CLR-71
'' as Address1,
'' as Address2,
'' as Address3,
'' as Address4,
'' as Address5,
'' AS CITY,
'' as [State],
'' as Country,
'' as PostalCode,
'' as DOB,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyStatus,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vbl.Claim_Status, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as ClaimStatus,
vbl.Risk_Inception_Date as PolicyStartDate,
vbl.Risk_Expiry_Date as PolicyEndDate,
--'' as ClaimsHandler,
case when isnull(mce.CLM_HNDLR_NAME,'Uncoded') = 'Uncoded' then '' else isnull(mce.CLM_HNDLR_NAME,'Uncoded') end [ClaimsHandler], ---taking from hitlist report
'' as ClaimPaymentAuthorizerName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MPD.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as UnderwriterName,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vbl.Binder_UMR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as PolicyNumber,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(vbl.Internal_Reference, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as ClaimReferenceNumber,
TRIM(REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')) as Branch,
NULL as PremiumAmount,
NULL as TotalPaid,
vbl.Year_Of_Account as YearOfAccount,
vbl.Location_Of_Loss_Country as LocationOfLossCountry,
vbl.Date_Of_Loss_From as DateOfLossFrom
from edw_preprod.dbo.VIPR_Bordereaux_LloydsClaim vbl (nolock) 
left join #MPD1 mpd (nolock) on vbl.Internal_Reference = mpd.plcy_nbr
left  join edw_preprod.dbo.map_claim_edw mce (nolock) on mce.CLM_MSTR_REF = vbl.Claim_Reference -----taking from hitlist report for claim handler column
--left join EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined vbpc on vbl.Internal_Reference = vbpc.Internal_Reference -- Query is running much longer when joined with vbpc.
where
vbl.Full_Name_Or_Company_Name not in ('---','')
and vbl.Claimant_Name not in ('---','')
AND ISNUMERIC(vbl.Claimant_Name) = 0
AND vbl.Claim_Status NOT IN ( 'Closed', 'C', 'File Closed', 'Declined', 'Withdrawn', 'Duplicate', 'CLOSE', 'Resolved', 'Re-closed', 'Closed this month' )
	   ;

	   --------------------------------------------------------------------------------------------

             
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

