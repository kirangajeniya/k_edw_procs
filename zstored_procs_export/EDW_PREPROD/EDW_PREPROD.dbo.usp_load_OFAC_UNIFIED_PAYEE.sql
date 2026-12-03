-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_UNIFIED_PAYEE


CREATE PROCEDURE [dbo].[usp_load_OFAC_UNIFIED_PAYEE]
AS

/*****************************************************************************
**  Name:   dbo.usp_load_OFAC_UNIFIED_PAYEE
**  Desc:   This proc loads Payee data for Genius,Websure,OpenBox,IVOS,EBAO,Premium
**          Source Systems into
**          EDW_PREPROD.dbo.[dbo].[OFAC_Unified_Detail_Temp].

 -----------------   ---------------------------------------
**   Author              Description
**  -----------------   ---------------------------------------
**  Pavithra Vadlamudi  Initial Version.
                        Indiviual queries are created to insert data into unified detail temp table.
                        The queries are seperated based on the Source System for Payee Service.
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

---------------------Genius,Websure,Openbox------------------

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
[City],
[State],
[Country],
[PostalCode],
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[Branch],
[LOB],
[Department],
[PremiumAmount],
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom])
SELECT distinct 
    CONVERT(NVARCHAR(255),TRIM(mce.claim_source)) as [SourceSystem],
    'Payee' as [EntityDescription],
     CONVERT(NVARCHAR(800),TRIM(mpe.PAYEE_LEGEL_NM))  as [Name],
     CONVERT(NVARCHAR(1000),TRIM(mpe.PAYEE_CD))  as [Code],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address1],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address2],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address3],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address4],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address5],
    '' as [City],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [State],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Country],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_POST_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [PostalCode],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyStatus],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimStatus],
    mpd.INCEPT__1 as [PolicyStartDate],
    mpd.EXP__1 as [PolicyEndDate],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [UnderwriterName],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimsHandler],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimPaymentAuthorizerName],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyNumber],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_MSTR_REF, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimReferenceNumber],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Branch],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LOB],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Department],
    rdu.PREMIUMUSD as [PremiumAmount],
    mce.CLM_PD_ORIG as [TotalPaid],
    YEAR(mce.ATTCH_DT) as [YearOfAccount],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.LOSS_AREA_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LocationOfLossCountry],
    mce.DT_LOSS_FROM as [DateOfLossFrom]
FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW (nolock) mpe
    --inner join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM (nolock) rdc
        --on mpe.BE_ID = rdc.PAYEE_OID
    inner join #mce mce
        on mpe.BE_ID = mce.PAYEE_OID
    left join [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT (nolock)  mpd
        on mce.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
    left join #rs_direct_underwriting_temp rdu
        on mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
where mce.claim_source in ('Genius','Openbox','Websure')
      and mpd.END_DATE = '9999-12-31' and mpe.[END_DATE] = '9999-12-31'
      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
      and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

------------------------------Websure----------------------------------

--INSERT INTO [dbo].[OFAC_Unified_Detail_Temp]
--([SourceSystem],
--[EntityDescription],
--[Name],
--[Code],
--[Address1],
--[Address2],
--[Address3],
--[Address4],
--[Address5],
--[City],
--[State],
--[Country],
--[PostalCode],
--[PolicyStatus],
--[ClaimStatus],
--[PolicyStartDate],
--[PolicyEndDate],
--[UnderwriterName],
--[ClaimsHandler],
--[ClaimPaymentAuthorizerName],
--[PolicyNumber],
--[ClaimReferenceNumber],
--[Branch],
--[LOB],
--[Department],
--[PremiumAmount],
--[TotalPaid],
--[YearOfAccount],
--[LocationOfLossCountry],
--[DateOfLossFrom])
--SELECT distinct 
--    TRIM(vmpde.policy_source) as [SourceSystem],
--    'Payee' as [EntityDescription],
--    TRIM(mpe.PAYEE_LEGEL_NM) as [Name],
--    TRIM(mpe.PAYEE_CD) as [Code],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address1],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address2],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address3],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address4],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address5],
--  '' as [City],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Country],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_POST_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [PostalCode],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyStatus],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimStatus],
--    vmpde.INCEPT__1 as [PolicyStartDate],
--    vmpde.EXP__1 as [PolicyEndDate],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [UnderwriterName],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimsHandler],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimPaymentAuthorizerName],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyNumber],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_MSTR_REF, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimReferenceNumber],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Branch],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [LOB],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpde.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Department],
--    rdu.PREMIUMUSD as [PremiumAmount],
--    rdc.CLM_PD_ORIG as [TotalPaid],
--    YEAR(mce.ATTCH_DT) as [YearOfAccount],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.LOSS_AREA_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [LocationOfLossCountry],
--    mce.DT_LOSS_FROM as [DateOfLossFrom]
--FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW mpe
--    left join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM rdc
--        on mpe.BE_ID = rdc.PAYEE_OID
--    left join #mce mce
--        on rdc.CLM_SECT_OID = mce.BE_ID
--    left join [EDW_PREPROD].[dbo].vw_MAP_POLICY_DIRECT_EDW  vmpde
--        on rdc.DIRECT_MSTR_PLCY_OID = vmpde.BE_ID
--    left join #rs_direct_underwriting_temp rdu
--        on vmpde.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
--where vmpde.[policy_source] = 'WEBSURE' 
--    and vmpde.END_DATE = '9999-12-31'
--      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
--      and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

---------------------------------OpenBox--------------------------------------------

--INSERT INTO [dbo].[OFAC_Unified_Detail_Temp]
--([SourceSystem],
--[EntityDescription],
--[Name],
--[Code],
--[Address1],
--[Address2],
--[Address3],
--[Address4],
--[Address5],
--[City],
--[State],
--[Country],
--[PostalCode],
--[PolicyStatus],
--[ClaimStatus],
--[PolicyStartDate],
--[PolicyEndDate],
--[UnderwriterName],
--[ClaimsHandler],
--[ClaimPaymentAuthorizerName],
--[PolicyNumber],
--[ClaimReferenceNumber],
--[Branch],
--[LOB],
--[Department],
--[PremiumAmount],
--[TotalPaid],
--[YearOfAccount],
--[LocationOfLossCountry],
--[DateOfLossFrom])
--SELECT distinct 
--    TRIM(mpd.policy_source) as [SourceSystem],
--    'Payee' as [EntityDescription],
--    TRIM(mpe.PAYEE_LEGEL_NM) as [Name],
--    TRIM(mpe.PAYEE_CD) as [Code],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address1],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address2],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address3],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address4],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Address5],
--  TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [City],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [State],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [Country],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_POST_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) as [PostalCode],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyStatus],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimStatus],
--    mpd.INCEPT__1 as [PolicyStartDate],
--    mpd.EXP__1 as [PolicyEndDate],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [UnderwriterName],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimsHandler],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimPaymentAuthorizerName],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyNumber],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_MSTR_REF, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [ClaimReferenceNumber],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Branch], --CLR-73
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [LOB],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [Department],
--    rdu.PREMIUMUSD as [PremiumAmount],
--    rdc.CLM_PD_ORIG as [TotalPaid],
--    YEAR(mce.ATTCH_DT) as [YearOfAccount],
--    TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.LOSS_AREA_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [LocationOfLossCountry],
--    mce.DT_LOSS_FROM as [DateOfLossFrom]
--FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW mpe
--    left join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM rdc
--        on mpe.BE_ID = rdc.PAYEE_OID
--    left join #mce mce
--        on rdc.CLM_SECT_OID = mce.BE_ID
--    left join [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT mpd
--        on rdc.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
--    left join #rs_direct_underwriting_temp rdu
--        on mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
--where mpd.[policy_source] = 'OPENBOX'
--    and mpd.END_DATE = '9999-12-31'
--      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
--      and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );
 
--------------------------------IVOS----------------------------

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
[City],
[State],
[Country],
[PostalCode],
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[Branch],
[LOB],
[Department],
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom])
SELECT distinct  
     CONVERT(NVARCHAR(255),TRIM(mce.CLAIM_SOURCE)) as [SourceSystem],
    'Payee' as [EntityDescription],
     CONVERT(NVARCHAR(800),TRIM(mpe.PAYEE_LEGEL_NM)) as [Name],
     CONVERT(NVARCHAR(1000),TRIM(mpe.PAYEE_CD)) as [Code],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address1],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address2],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address3],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address4],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address5],
    '' as [City],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [State],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Country],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_POST_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [PostalCode],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyStatus],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimStatus],
    vmpc.INCEPT__1 as [PolicyStartDate],
    vmpc.EXP__1 as [PolicyEndDate],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [UnderwriterName],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimsHandler],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimPaymentAuthorizerName],
    /*TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.PLCY_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as [PolicyNumber],--old*/
     CONVERT(NVARCHAR(800),TRIM(REPLACE(REPLACE(REPLACE(REPLACE(MCE.MSTR_PLCY_PARENT, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))) as Policynumber, ---new
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_MSTR_REF, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimReferenceNumber], -- CLM_MSTR_REF column not exist in vw_MAP_POLICY_CLAIM but it exist in MAP_PAYEE_EDW
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Branch],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LOB],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(vmpc.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Department],
    mce.CLM_PD_ORIG as [TotalPaid],
    YEAR(mce.ATTCH_DT) as [YearOfAccount],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.LOSS_AREA_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LocationOfLossCountry],
    mce.DT_LOSS_FROM as [DateOfLossFrom]
FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW (nolock) mpe
    --inner join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM (nolock) rdc
     --   on mpe.BE_ID = rdc.PAYEE_OID
    inner join #mce mce
        on mpe.BE_ID = mce.PAYEE_OID
    inner join [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT (nolock) mpd
        on mce.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
    inner join EDW_PREPROD.dbo.vw_MAP_POLICY_CLAIM (nolock) vmpc
    on mce.MSTR_PLCY_PARENT=vmpc.BE_ID
where mce.CLAIM_SOURCE='iVOS'
and mpd.END_DATE = '9999-12-31' and mpe.[END_DATE] = '9999-12-31'
      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
      and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

----------------------------------------EBAO---------------------------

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
[City],
[State],
[Country],
[PostalCode],
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[Branch],
[LOB],
[Department], 
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom])
SELECT distinct 
     CONVERT(NVARCHAR(255),TRIM(mce.CLAIM_SOURCE)) as [SourceSystem],
    'Payee' as [EntityDescription],
     CONVERT(NVARCHAR(800),TRIM(mpe.PAYEE_LEGEL_NM)) as [Name],
     'EBAO_' + CONVERT(NVARCHAR(1000),REPLACE(LTRIM(RTRIM(mpe.PAYEE_LEGEL_NM)),' ','')) as [Code],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address1],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address2],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address3],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_4, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address4],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ADDR_LN_5, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address5],
    '' as [City],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_ST, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [State],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_CTRY, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Country],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpe.PAYEE_POST_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [PostalCode],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyStatus],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_STAT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimStatus],
    MPD.INCEPT__1 as PolicyStartDate,
    MPD.EXP__1 as PolicyEndDate ,   
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [UnderwriterName],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_HNDLR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimsHandler],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.AUTH_BY_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimPaymentAuthorizerName],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.MSTR_PLCY_PARENT, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyNumber],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CLM_MSTR_REF, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimReferenceNumber],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.BRANCH_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Branch],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LOB],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mpd.PLCY_PROD_DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Department], 
    mce.CLM_PD_ORIG as [TotalPaid],
    YEAR(mce.ATTCH_DT) as [YearOfAccount],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.LOSS_AREA_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LocationOfLossCountry],
    mce.DT_LOSS_FROM as [DateOfLossFrom]
FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW (nolock) mpe
    --inner join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM (nolock) rdc
      --  on mpe.BE_ID = rdc.PAYEE_OID
    left join #mce mce
        on mpe.BE_ID = mce.PAYEE_OID
    left join [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT (nolock) mpd
        on mce.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
where mce.CLAIM_SOURCE='EBAO'
      and mpd.END_DATE = '9999-12-31' and mpe.[END_DATE] = '9999-12-31'
      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
      and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

----------------------------------------------Premium---------------------------------

/* we are using cte table for substring of clmt_code to join with clm100 to get the icno*/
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
[City],
[State],
[Country],
[PostalCode], 
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[ICNo],
[Branch],
[LOB],
[Department],
[PremiumAmount],
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom])
SELECT DISTINCT
         CONVERT(NVARCHAR(255),TRIM(mce.claim_source)) AS [SourceSystem],
        'Payee' AS [EntityDescription],
         CONVERT(NVARCHAR(800),TRIM(mpe.PAYEE_LEGEL_NM)) AS [Name],
         CONVERT(NVARCHAR(1000),TRIM(mpe.PAYEE_CD)) AS [Code],
         CONVERT(NVARCHAR(4000),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ADDR_LN_1), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Address1],
         CONVERT(NVARCHAR(4000),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ADDR_LN_2), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Address2],
         CONVERT(NVARCHAR(4000),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ADDR_LN_3), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Address3],
         CONVERT(NVARCHAR(4000),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ADDR_LN_4), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Address4],
         CONVERT(NVARCHAR(4000),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ADDR_LN_5), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Address5],
        '' AS [City],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_ST), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [State],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_CTRY), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [Country],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpe.PAYEE_POST_CD), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',',' ')) AS [PostalCode],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.PLCY_STAT_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [PolicyStatus],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mce.CLM_STAT_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [ClaimStatus],
        ape.INCEPT__1 AS [PolicyStartDate],
        ape.EXP__1 AS [PolicyEndDate],
        CONVERT(NVARCHAR(255), REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.UW_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [UnderwriterName],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mce.CLM_HNDLR_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [ClaimsHandler],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(acpae.BE_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [ClaimPaymentAuthorizerName],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.PLCY_NBR), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [PolicyNumber],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mce.CLM_MSTR_REF), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','') )AS [ClaimReferenceNumber],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(xmm600.icno), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [ICNo],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.BRANCH_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [Branch],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.PLCY_LOB_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [LOB],
         CONVERT(NVARCHAR(255),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mpd.PLCY_PROD_DEPT_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [Department],
        rdu.PREMIUMUSD AS [PremiumAmount],
        mce.CLM_PD_ORIG AS [TotalPaid],
        YEAR(mce.ATTCH_DT) AS [YearOfAccount],
         CONVERT(NVARCHAR(800),REPLACE(REPLACE(REPLACE(REPLACE(TRIM(mce.LOSS_AREA_NAME), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '), ',','')) AS [LocationOfLossCountry],
        mce.DT_LOSS_FROM AS [DateOfLossFrom]
    FROM EDW_PREPROD.dbo.MAP_PAYEE_EDW (nolock) mpe
    --inner JOIN EDW_PREPROD.whsusr.RS_DIRECT_CLAIM (nolock) rdc
    --    ON mpe.BE_ID = rdc.PAYEE_OID
    inner JOIN #mce mce
        ON mpe.BE_ID = mce.PAYEE_OID
    LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT (nolock) mpd
        ON mce.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
    LEFT JOIN #rs_direct_underwriting_temp rdu
        ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
    LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW (nolock) ape
        ON mpd.MSTR_PLCY_CD = ape.MSTR_PLCY_CD
    LEFT JOIN EDW_PREPROD.dbo.ATT_CLAIM_PAYMENT_AUTHORI_EDW (nolock) acpae
        ON mce.BE_ID = acpae.BE_ID
    LEFT JOIN #All_Premium_clm100_temp clm100
        ON SUBSTRING(mce.CLMT_CODE, 4, LEN(mce.CLMT_CODE) - 4) COLLATE DATABASE_DEFAULT = clm100.claim COLLATE DATABASE_DEFAULT
    LEFT JOIN #All_Premium_xmm600_temp xmm600
        ON clm100.insref COLLATE DATABASE_DEFAULT = xmm600.acno COLLATE DATABASE_DEFAULT
    WHERE mce.claim_source = 'PREMIUM'
        AND mpd.END_DATE = '9999-12-31' and mpe.[END_DATE] = '9999-12-31'
        AND mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID','Not classified at this level' )
        AND ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

 ------------------------------------------TIRS------------------------------------------------------

 If(OBJECT_ID('tempdb..#total_paid_temp') Is Not Null)
Begin
    Drop Table #total_paid_temp
End;


select  t.TIRS_CLM_CD,sum(ric.CLAIM_TOTAL_PAID) SUM_TOTAL_PAID into #total_paid_temp
from [WHSUSR].[RS_RI_CLAIMS] (nolock) ric
	LEFT JOIN [dbo].[MAP_TIRS_CLM] (nolock) t ON ric.[CLM_TXN_OID] = t.[BE_ID]
where 
	CLAIM_TOTAL_PAID > 0
	and isnull(t.TIRS_CLM_STATUS_CD, '') = 'O'
	and t.END_DATE = '9999-12-31'
	and  ISNUMERIC(t.CLMT) != 1 
	and isnull(t.CLMT,'') not in ('', 'Not classified at this level')
	and t.CLMT NOT LIKE '%UNKNOWN%'
group by TIRS_CLM_CD;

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
[City],
[State],
[Country],
[PostalCode],
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[Branch],
[LOB],
[Department],
 [PremiumAmount],
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom])
   SELECT distinct  
    'TIRS' as [SourceSystem],
    'Payee' as [EntityDescription],
     CONVERT(NVARCHAR(800),TRIM(mtc.PAYEE)) as [Name],
     CONVERT(NVARCHAR(1000),TRIM('TIRS_' + REPLACE(mtc.PAYEE,' ',''))) as [Code], 
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.addr_1, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address1],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.addr_2, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address2],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.addr_3, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address3],
     CONVERT(NVARCHAR(4000),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.city, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Address4],
    '' as [Address5],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.city, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [City],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.[state], CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [State],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xc.desc_txt, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [Country],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xpb.zip_cd, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' ')))) as [PostalCode],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CNTRCT_STATUS_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyStatus], -- Need description for policy status as we are getting the status flag as A,U,V,T
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mtc.TIRS_CLM_STATUS_CD_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimStatus],
    mce.INCEPT_DT as [PolicyStartDate],
    mce.EXP_DT as [PolicyEndDate],
    CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CUR_UW_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',''))))  as [UnderwriterName],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mtc.EXMNR_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimsHandler],
    '' as [ClaimPaymentAuthorizerName], 
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.CONTRACT_NBR, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [PolicyNumber],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mtc.TIRS_CLM_CD, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [ClaimReferenceNumber],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.SunBranchCode, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Branch],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mtc.TIRS_LOB_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LOB],
     CONVERT(NVARCHAR(255),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(mce.DEPT_NAME, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [Department], 
    NULL as [PremiumAmount],
    tpt.SUM_TOTAL_PAID as [TotalPaid],
    year(rtcr.YearofAccount) as [YearOfAccount],
     CONVERT(NVARCHAR(800),TRIM((REPLACE(REPLACE(REPLACE(REPLACE(xc.desc_txt, CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',','')))) as [LocationOfLossCountry],
    ltd.LossDate as [DateOfLossFrom]
FROM [EDW_PREPROD].[dbo].[MAP_TIRS_CLM] (nolock) mtc
    left join  SRC_TIRS_DB.dbo.claim (nolock) c
    on mtc.TIRS_CLM_CD= convert(varchar(255),c.clm_key)
    left join SRC_TIRS_DB.dbo.xrf_prod_branches (nolock) xpb 
    on c.payee_br_key= xpb.prod_br_key
    left join SRC_TIRS_DB.dbo.xrf_country (nolock) xc
     on xpb.country_cd = xc.country_cd
    left join  EDW_PREPROD.WHSUSR.RS_RI_Claims  (nolock) rrc
    on mtc.BE_ID= rrc.clm_txn_oid
    left join EDW_PREPROD.dbo.MAP_CONTRACT_edw (nolock) mce
    on rrc.[CNTRCT_SEC_OID]=mce.[BE_ID]
    left join EDW_PREPROD.dbo.LOOKUP_TIRS_DIARY (nolock) ltd 
    on mtc.CEDNG_REF_NBR =ltd.CedingClaimRef
    left join EDW_PREPROD.dbo.RS_TIRS_CURRENCY_REVAL (nolock) rtcr 
    on mtc.BE_ID = rtcr.contract_nbr
	left join #total_paid_temp tpt on tpt.TIRS_CLM_CD=mtc.TIRS_CLM_CD
    where  ISNUMERIC(PAYEE) != 1  
    AND mtc.end_date > getdate() and
	isnull(c.status_flg,'') = 'O' and
	isnull(mtc.TIRS_CLM_STATUS_CD, '') = 'O'
	and isnull(mtc.CLMT,'') not in ('', 'Not classified at this level')
	and mtc.CLMT NOT LIKE '%UNKNOWN%'
	and mce.END_DATE = '9999-12-31'
	and mce.CEDNG_COMPANY_CD NOT IN ('-9999', 'NOOID', 'Not classified at this level');

-----------------------------------------------Premium Singapore ----------------------------------------------   
--Premium Singapore is added in above query as part of a Common Premium for all regions

/*with pps_cte1
as (select top 100 *,
         SUBSTRING(mce1.CLMT_CODE, 4, LEN(mce1.CLMT_CODE) - 4)
                     as claimant_code_acno
    from EDW_PREPROD.DBO.MAP_CLM_EDW mce1
      WHERE mce1.CLMT_CODE= TRIM(('PSG001280P'))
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
[State],
[Country],
[PostalCode],
[DOB],
[PolicyStatus],
[ClaimStatus],
[PolicyStartDate],
[PolicyEndDate],
[PaymentAuthorizationDate],
[UnderwriterName],
[ClaimsHandler],
[ClaimPaymentAuthorizerName],
[PolicyNumber],
[ClaimReferenceNumber],
[ICNo],
[Branch],
[LOB],
[Department],
[PremiumAmount],
[TotalPaid],
[YearOfAccount],
[LocationOfLossCountry],
[DateOfLossFrom]) 
SELECT distinct top 100 
    'Premium HongKong' as [SourceSystem],
    'Payee' as [EntityDescription],
    mpe.PAYEE_LEGEL_NM as [Name],
    mpe.PAYEE_CD as [Code],
    mpe.PAYEE_ADDR_LN_1 as [Address1],
    mpe.PAYEE_ADDR_LN_2 as [Address2],
    mpe.PAYEE_ADDR_LN_3 as [Address3],
    mpe.PAYEE_ADDR_LN_4 as [Address4],
    mpe.PAYEE_ADDR_LN_5 as [Address5],
    mpe.PAYEE_ST as [State],
    mpe.PAYEE_CTRY as [Country],
    mpe.PAYEE_POST_CD as [PostalCode],
    '' as [DOB],
    mpd.PLCY_STAT_NAME as [PolicyStatus],
    mce.CLM_STAT_NAME as [ClaimStatus],
    ape.INCEPT__1 as [PolicyStartDate],
    ape.EXP__1 as [PolicyEndDate],
    '' as [PaymentAuthorizationDate],
    mpd.UW_NAME as [UnderwriterName],
    mce.CLM_HNDLR_NAME as [ClaimsHandler],
    acpae.BE_NAME as [ClaimPaymentAuthorizerName], 
    mpd.PLCY_NBR as [PolicyNumber],
    mce.CLMT_CODE as [ClaimReferenceNumber],
    phxmm.acno as [ICNo],-- mce1.claimant_code_acno,clm100.claim,clm100.insref,phxmm.acno,
    mpd.BRANCH_NAME as [Branch],
    mpd.PLCY_LOB_NAME as [LOB],
    mpd.PROD_NAME as [Department],
    rdu.PREMIUMUSD as [PremiumAmount],
    rdc.CLM_PD_ORIG as [TotalPaid],
    YEAR(mce.ATTCH_DT) as [YearOfAccount],
    mce.LOSS_AREA_NAME as [LocationOfLossCountry],
    mce.DT_LOSS_FROM as [DateOfLossFrom]
FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW mpe
    left join [EDW_PREPROD].[whsusr].RS_DIRECT_CLAIM rdc
        on mpe.BE_ID = rdc.PAYEE_OID
    left join [EDW_PREPROD].[dbo].[MAP_CLM_EDW] mce
        on rdc.CLM_SECT_OID = mce.BE_ID
    left join [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT mpd
        on rdc.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
    left join [EDW_PREPROD].[WHSUSR].RS_DIRECT_UNDERWRITING rdu
        on mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
         JOIN EDW_PREPROD.DBO.ATT_PLCY_EDW ape
        ON mpd.MSTR_PLCY_CD = ape.MSTR_PLCY_CD
        LEFT JOIN EDW_PREPROD.dbo.ATT_CLAIM_PAYMENT_AUTHORI_EDW acpae
        on mce.BE_ID=acpae.BE_ID
    left join pps_cte1 mce1
        on mce.CLMT_CODE = mce1.CLMT_CODE
        left join AW_SRC.premium_hongkong.clm100 clm100 
        on mce1.claimant_code_acno COLLATE DATABASE_DEFAULT=clm100.claim COLLATE DATABASE_DEFAULT
         and    clm100.claim COLLATE SQL_Latin1_General_CP1_CI_AS = SUBSTRING(
        TRIM('PSG001280P'), 
        4, 
        LEN(TRIM('PSG001280P')) - 4 ) 
    LEFT JOIN AW_SRC.premium_hongkong.xmm600 phxmm
        ON clm100.insref COLLATE DATABASE_DEFAULT = phxmm.acno COLLATE DATABASE_DEFAULT
where  mce.CLMT_CODE like TRIM(('PSG001280P')) 
      and mpd.END_DATE = '9999-12-31'
      and mpe.PAYEE_CD NOT IN ( '-9999', 'NOOID' )
     and ISNULL(mce.[CLM_STAT_NAME], 'Closed') NOT IN ( 'Finalised', 'Closed' );

    */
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

