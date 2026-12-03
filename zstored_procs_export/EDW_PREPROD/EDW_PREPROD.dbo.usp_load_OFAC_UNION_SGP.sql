-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_UNION_SGP


-- exec [EDW_PREPROD].[dbo].[usp_load_OFAC_UNION_SGP]
CREATE PROCEDURE [dbo].[usp_load_OFAC_UNION_SGP]
AS
/*****************************************************************************
**  Name:	dbo.usp_load_OFAC_UNION_SGP
**  Desc:	This proc loads data into
**      EDW_PREPROD.dbo.OFAC_UNION_SGP.
**  ----------  -----------------   ---------------------------------------
**  Date        Author              Description
**  ----------	-----------------   ---------------------------------------
**  01/28/2015	Robert Mc Gonigle	Initial version.
**  								Separated each table load out of
**  								EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
**  								into individual stored procs in EDW_PREPROD.
**  								AccuRev 1210, INC0187529, CCB #4695.
**  06/20/2016	Tom Q				Revised SUN Add Logic to better dedupe OFAC data coming from SUN
**  01/28/2015	Robert Mc Gonigle	Removed WHERE clause in Openbox data section.
**  								AccuRev 2875, INC0316323, CCB #7587.
**  2019-05-08	Max Hill			Switch to use MAP_POLICY_DIRECT and MAP_CONTRACT_EDW as sources and filter on active statuses and open claims
**  2020-06-02  Colin Daley			Changed SUN source queries to new database (EDW-5057)
**  2020-08-11  Colin Daley			EDW-5192: In Direct Broker section, where the broker company legal name is NULL/BLANK, set to broker code.
**  								Also, remove filter on companylegalname <> 'Uncoded' so these are identified during reconciliation and we can decide what to do with them.
**  2020-08-24	Colin Daley			EDW-4956: Adding Payees for new and existing sources from MAP_PAYEE_EDW. Clean up - removing SUN date check for initial load.
**  2020-08-26	Colin Daley			EDW-4950: Combining Payees / DUA into this proc so those can be deprecated. Changing to use MAP_CLM_EDW instead of MAP_CLAIM_EDW
**  2020-12-18  Colin Daley			EDW-6605: Adding update stats to improve performance
**  2020-01-19  Colin Daley			EDW-6683: adding explicit conversion to direct broker section as reduces memory request by 90%.
**  								Removing update stats as no improvement
**  2021-02-18	Colin Daley			EDW-4951: adding TIRS Payee & Claimant
**  2021-02-18	Colin Daley			EDW-6397: adding two more SUN source tables
**  2021-02-18	Colin Daley			EDW-6392: Update SUN Company Codes to include the BU/table name so they are unique.
**  								The history of SUN company codes (without BUs) will be 'archived' by update and can be identified by removing the BU_ from the company code.
**  								Add an update which makes all SUN system entities isactive = 1 where iscurrent =1 as these cannot be deactivated.
**  2021-04-27  Colin Daley			SD-151007: Remove TIRS Insured section as already covered by Assured RI section. Move address info to Claimants, Payee address info is not avail. 
**  2021-06-14  Colin Daley			ECU-21: Improving performance by getting data for Direct Broker and Direct Assured from dim tables instead of MPD
**  2021-12-14	ststeedman          Removed all the lines like this for SUN: "([...] AND GETDATE() >= '2021-04-14') OR GETDATE() <= '2021-04-13'"
**  2021-12-14	ststeedman          SD-157388 OBS1461 - Rulebook does not currently feed into Compliance Link.  Added Rulebook
**  2022-02-21  ststeedman          SD-178459 removed Vault data from Compliance Link EDW Feeds
**  2022-03-02  ststeedman          SD-179990 Only load the current broker/insured info for a given quote to Compliance Link, using CurrentRecordEntryID
**  2022-03-08  ststeedman          SD-171111 AORTA-VIPR Compliance Link.  Removed AORTA and added VIPR
**  2022-06-10  ststeedman          SD-190096 Quarterly Compliance Link Reconciliation.  Replace accents and symbols and reduce max companycode length to 120
**  2022-08-19  ststeedman          SD-203746 Exclude records with NULL companycode from OFAC table and export to Compliance Link
**  2022-09-09  ststeedman          SD-204070 MAS Alert Project List - Baseline copy of OFAC_UNION
**  2022-09-16  rochamberlain		SD-204070 Added filters to limit output to business originated from singaport branch. Removed SUN and VIPR as sources
******************************************************************************
[Row  104] Direct Assured
[Row  161] Direct Broker
[Row  214] Direct Claimant
[Row  249] RI Assured - includes TIRS
[Row  290] RI Broker - Includes Openbox, TIRS
[Row  331] Payee Direct
[Row  398] TIRS Payees. This includes Openbox RI
[Row  405] TIRS Claimant. This includes Openbox RI
[Row  446] (Removed) DUA [AORTA] 
[Row  630] VIPR
[Row  793] SUN
[Row 1050] Rulebook
[Row 1150] Insert into dbo.OFAC_UNION_SGP_temp
[Row 1218] Insert into dbo.OFAC_UNION_SGP
[Row 1324] EDW-6392: SUN suppliers cannot be deactivated
******************************************************************************/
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

	TRUNCATE TABLE dbo.OFAC_UNION_SGP_temp
	TRUNCATE TABLE dbo.OFAC_UNION_SGP_detail_temp

--------------------------------------------------------------------------------
-- Insert into dbo.OFAC_UNION_SGP_detail_temp 
--------------------------------------------------------------------------------

    ----------------------------------------------------------------------------
    -- Direct Assured
    ----------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
	----------------------------------------------------------------------------
		(
			[CompanyLegalName],
			[CompanyCode],
			[AddressLine1],
			[AddressLine2],
			[AddressLine3],
			[AddressLine4],
			[AddressLine5],
			[City],
			[State],
			[Country],
			[ZipCode],
			[System]
		)
	----------------------------------------------------------------------------
	SELECT DISTINCT 
	----------------------------------------------------------------------------
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(assrd.[ASSRD_LEGAL_NM]))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(assrd.[ASSRD_CD]))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ADDR_1])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ADDR_2])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ADDR_3])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ADDR_4])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ADDR_5])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(VARCHAR(20), '') COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_ST])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_CTRY])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(assrd.[ASSRD_POSTAL_CD])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(VARCHAR(20), LTRIM(RTRIM(p.[policy_source]))) COLLATE Latin1_General_CI_AI [System]
	----------------------------------------------------------------------------
	FROM dbo.ATT_ASSRD_EDW assrd
	----------------------------------------------------------------------------
	     JOIN	[dbo].[MAP_POLICY_DIRECT] p ON assrd.BE_ID = p.ASSRD
	LEFT JOIN	[WHSUSR].[RS_DIRECT_CLAIM] clm ON clm.[DIRECT_MSTR_PLCY_OID] = p.[BE_ID] AND p.MSTR_PLCY_CD_1 IN ('1','Not Classified at this level')
	LEFT JOIN	[dbo].[MAP_CLM_EDW] c ON clm.[CLM_SECT_OID] = c.[BE_ID]
	----------------------------------------------------------------------------
	WHERE 
	----------------------------------------------------------------------------
	        p.[END_DATE] = '9999-12-31'
	    AND p.[policy_source] != 'VAULT' -- 2022-02-21 SAS SD-178459 Removed Vault data from Compliance Link EDW Feeds
		AND NOT p.[ASSRD_CD] IN ('-9999', 'NOOID')
	    ------------------------------------------------------------------------
		AND (
				p.[EXP__1] >= GETDATE()
            OR  ISNULL(c.[CLM_STAT_NAME], 'Closed') NOT IN ('Finalised','Closed')
		    )
		AND p.BRANCH_NAME IN('AWAC Singapore'
							,'AWAC Singapore Astra'
							);
    ----------------------------------------------------------------------------

    ----------------------------------------------------------------------------
    -- Direct Broker
    ----------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
    ----------------------------------------------------------------------------
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
    ----------------------------------------------------------------------------
	SELECT DISTINCT
    ----------------------------------------------------------------------------
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(ISNULL(NULLIF(brkr.BRKR_LEGAL_NM,''),brkr.BRKR_CD)))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(brkr.BRKR_CD))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ADDR_LN_1])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ADDR_LN_2])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ADDR_LN_3])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ADDR_LN_4])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ADDR_LN_5])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(NVARCHAR(20), '') COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_ST])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(CASE WHEN p.[policy_source] = 'Steadfast' THEN ISNULL(brkr.[BRKR_CTRY], 'Australia') ELSE brkr.[BRKR_CTRY] END)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(brkr.[BRKR_POSTAL_CD])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(NVARCHAR(20), LTRIM(RTRIM(p.[policy_source]))) COLLATE Latin1_General_CI_AI [System]
    ----------------------------------------------------------------------------
	FROM		dbo.att_brkr_edw brkr
    ----------------------------------------------------------------------------
	     JOIN	[dbo].[MAP_POLICY_DIRECT] p ON brkr.BE_ID = p.BRKR
	LEFT JOIN	[WHSUSR].[RS_DIRECT_CLAIM] clm ON clm.[DIRECT_MSTR_PLCY_OID] = p.[BE_ID]
	LEFT JOIN	[dbo].[MAP_CLM_EDW] c ON clm.[CLM_SECT_OID] = c.[BE_ID]
    ----------------------------------------------------------------------------
	WHERE
    ----------------------------------------------------------------------------
            p.[END_DATE] = '9999-12-31'
	    AND p.[policy_source] != 'VAULT' -- 2022-02-21 SAS SD-178459 Removed Vault data from Compliance Link EDW Feeds
	    AND NOT p.[BRKR_CD] IN ('-9999', 'NOOID')
        ------------------------------------------------------------------------
	    AND (
	   		    p.[EXP__1] >= GETDATE()
		    OR  ISNULL(c.[CLM_STAT_NAME], 'Closed') NOT IN ('Finalised','Closed')
		    )
		AND p.BRANCH_NAME IN('AWAC Singapore'
							,'AWAC Singapore Astra'
							);
    ----------------------------------------------------------------------------

--------------------------------------------------------------------------------
	-- Direct Claimant
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[CLMT_LGL_NAME]))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[CLMT_CODE]))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_ADDR_LINE1])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_ADDR_LINE2])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_ADDR_LINE3])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_ADDR_LINE4])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), '') COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(NVARCHAR(20), '') COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_DOM_ST_NM])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_DOM_CTRY_NM])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CLMT_POST_CD])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(NVARCHAR(20), LTRIM(RTRIM(c.[CLAIM_SOURCE]))) COLLATE Latin1_General_CI_AI [System]
	FROM	[dbo].[MAP_CLM_EDW] c
	WHERE	[CLM_STAT_NAME] NOT IN ('Finalised','Closed')
	AND NOT c.[CLMT_CODE] IN ('-9999', 'NOOID')
	AND c.HNDL_BRNCH_NAME IN('AWAC Singapore'
							,'AWAC Singapore Astra'
							)

--------------------------------------------------------------------------------
	-- RI Assured - includes TIRS
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[CEDNG_COMPANY_NAME]))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[CEDNG_COMPANY_CD]))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDNG_ADDR_1])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDNG_ADDR_2])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDNG_ADDR_3])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), '') COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), '') COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(NVARCHAR(20), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDNG_CITY])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDING_STATE])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDING_COUNTRY])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[CEDNG_ZIP])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(NVARCHAR(20), LTRIM(RTRIM(c.[PLCY_SRC]))) COLLATE Latin1_General_CI_AI [System]
	FROM		[dbo].[MAP_CONTRACT_EDW] c
	LEFT JOIN	[WHSUSR].[RS_RI_CLAIMS] ric ON c.[BE_ID] = ric.[CNTRCT_SEC_OID]
	LEFT JOIN	[dbo].[MAP_TIRS_CLM] clm ON clm.[BE_ID] = ric.[CLM_TXN_OID]
	WHERE	c.[CEDNG_COMPANY_CD] NOT IN ('-9999', 'NOOID')
	AND		c.[END_DATE] = '9999-12-31'
	AND (
			c.[EXP_DT] >= GETDATE()
		OR  ISNULL([TIRS_CLM_STATUS_CD_NAME], 'Closed') != 'Closed'
		)
	AND SunBranchCode = 'SINGPO'

--------------------------------------------------------------------------------
	--RI Broker - Includes Openbox, TIRS
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[BRKR_COMPANY_NAME]))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(c.[BRKR_COMPANY_CD]))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BRKR_ADDR_1])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BRKR_ADDR_2])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BRKR_ADDR_3])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), '') COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), '') COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(NVARCHAR(20), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BRKR_CITY])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BROKER_STATE])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BROKER_COUNTRY])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(c.[BRKR_ZIP])), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(NVARCHAR(20), LTRIM(RTRIM(c.[PLCY_SRC]))) COLLATE Latin1_General_CI_AI [System]
	FROM		[dbo].[MAP_CONTRACT_EDW] c
	LEFT JOIN	[WHSUSR].[RS_RI_CLAIMS] ric ON c.[BE_ID] = ric.[CNTRCT_SEC_OID]
	LEFT JOIN	[dbo].[MAP_TIRS_CLM] clm ON clm.[BE_ID] = ric.[CLM_TXN_OID]
	WHERE	c.[BRKR_COMPANY_CD] NOT IN ('-9999', 'NOOID')
	AND		c.[END_DATE] = '9999-12-31'
	AND (
			c.[EXP_DT] >= GETDATE()
		OR  ISNULL([TIRS_CLM_STATUS_CD_NAME], 'Closed') != 'Closed'
		)
	AND SunBranchCode = 'SINGPO'

--------------------------------------------------------------------------------
	-- Payee Direct
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(py.PAYEE_LEGEL_NM))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(py.[PAYEE_CD]))) COLLATE Latin1_General_CI_AI [CompanyCode],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ADDR_LN_1)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine1],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ADDR_LN_2)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine2],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ADDR_LN_3)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine3],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ADDR_LN_4)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine4],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ADDR_LN_5)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [AddressLine5],
		CONVERT(NVARCHAR(20), '') COLLATE Latin1_General_CI_AI [City],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_ST)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [State],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_CTRY)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [Country],
		CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(py.PAYEE_POST_CD)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ')) COLLATE Latin1_General_CI_AI [ZipCode],
		CONVERT(NVARCHAR(20), LTRIM(RTRIM(c.CLAIM_SOURCE))) COLLATE Latin1_General_CI_AI [System]
	FROM      dbo.MAP_PAYEE_EDW py
	INNER JOIN	[WHSUSR].[RS_DIRECT_CLAIM] clm ON clm.[PAYEE_OID] = py.[BE_ID]
	INNER JOIN	[dbo].[MAP_CLM_EDW] c ON clm.[CLM_SECT_OID] = c.[BE_ID]
	LEFT JOIN [dbo].[MAP_POLICY_DIRECT] p
	ON clm.DIRECT_MSTR_PLCY_OID = p.BE_ID
	WHERE	py.[END_DATE] = '9999-12-31'
	AND py.PAYEE_CD NOT IN ('-9999', 'NOOID')
	AND ISNULL(c.[CLM_STAT_NAME], 'Closed') NOT IN ('Finalised','Closed')
	AND p.BRANCH_NAME IN('AWAC Singapore'
						,'AWAC Singapore Astra'
						) 

--------------------------------------------------------------------------------
	-- TIRS Payees. This includes Openbox RI
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		)
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(PAYEE))) COLLATE DATABASE_DEFAULT AS [CompanyLegalName] ,
		CONVERT(NVARCHAR(256), 'TIRS_'+REPLACE(LTRIM(RTRIM(PAYEE)),' ','')) COLLATE DATABASE_DEFAULT AS [CompanyCode],
		'' COLLATE DATABASE_DEFAULT AS [AddressLine1],
		'' COLLATE DATABASE_DEFAULT AS [AddressLine2],
		'' [AddressLine3],
		'' AS [AddressLine4],
		'' AS [AddressLine5],
		'' COLLATE DATABASE_DEFAULT AS [City],
		'' COLLATE DATABASE_DEFAULT AS [State],
		'' COLLATE DATABASE_DEFAULT AS [Country],
		'' COLLATE DATABASE_DEFAULT AS [ZipCode],
		CONVERT(NVARCHAR(20), 'TIRS') AS [System]
	FROM	[dbo].[MAP_TIRS_CLM] clm
	LEFT JOIN	[WHSUSR].[RS_RI_CLAIMS] ric
	ON clm.[BE_ID] = ric.[CLM_TXN_OID]
	LEFT JOIN [dbo].[MAP_CONTRACT_EDW] c
	ON ric.[CNTRCT_SEC_OID] = c.[BE_ID] 
	WHERE	ISNULL([TIRS_CLM_STATUS_CD_NAME], 'Closed') != 'Closed'
	-- Removing bad data - some company legal names are just numeric
	AND ISNUMERIC(PAYEE) != 1
	AND SunBranchCode = 'SINGPO'
--------------------------------------------------------------------------------
	-- TIRS Claimant. This includes Openbox RI
--------------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
		(
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System]
		) 
	SELECT DISTINCT
		CONVERT(NVARCHAR(256), LTRIM(RTRIM(CASE WHEN CLMT = 'INSURED' THEN INSRD ELSE CLMT END))) COLLATE DATABASE_DEFAULT AS [CompanyLegalName],
		CONVERT(NVARCHAR(256), 'TIRS_'+REPLACE(LTRIM(RTRIM(CASE WHEN CLMT = 'INSURED' THEN INSRD ELSE CLMT END)),' ','')) COLLATE DATABASE_DEFAULT AS [CompanyCode],
		CONVERT(NVARCHAR(256), MAX(REPLACE(LOC,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [AddressLine1],
		CONVERT(NVARCHAR(256), MAX(REPLACE(CNTY_NAME,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [AddressLine2],
		CONVERT(NVARCHAR(256), '') COLLATE DATABASE_DEFAULT AS [AddressLine3],
		CONVERT(NVARCHAR(256), '') COLLATE DATABASE_DEFAULT AS [AddressLine4],
		CONVERT(NVARCHAR(256), '') COLLATE DATABASE_DEFAULT AS [AddressLine5],
		CONVERT(NVARCHAR(20), MAX(REPLACE(CITY,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [City],
		CONVERT(NVARCHAR(256), MAX(REPLACE(STT_NAME,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [State],
		CONVERT(NVARCHAR(256), MAX(REPLACE(CTRY_NAME,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [Country],
		CONVERT(NVARCHAR(256), MAX(REPLACE(ZIP,'Not classified at this level',''))) COLLATE DATABASE_DEFAULT AS [ZipCode],
		'TIRS' AS [System]
	FROM	[dbo].[MAP_TIRS_CLM] clm
	LEFT JOIN	[WHSUSR].[RS_RI_CLAIMS] ric
	ON clm.[BE_ID] = ric.[CLM_TXN_OID]
	LEFT JOIN [dbo].[MAP_CONTRACT_EDW] c
	ON ric.[CNTRCT_SEC_OID] = c.[BE_ID]
	WHERE	ISNULL([TIRS_CLM_STATUS_CD_NAME], 'Closed') != 'Closed'
	AND CLMT IS NOT NULL
	AND CLMT != 'Not classified at this level'
	AND CLMT != ''
	-- Removing bad data - some company legal names are just numeric
	AND ISNUMERIC(CLMT) != 1
	AND CLMT NOT LIKE '%UNKNOWN%'
	AND SunBranchCode = 'SINGPO'
	GROUP BY CLMT, INSRD;

--------------------------------------------------------------------------------
	-- DUA [AORTA]
--------------------------------------------------------------------------------
-- 2022-03-08 SAS SD-171111 Removed
--------------------------------------------------------------------------------
	-- INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
	-- 	(
	-- 	[CompanyLegalName],
	-- 	[CompanyCode],
	-- 	[AddressLine1],
	-- 	[AddressLine2],
	-- 	[AddressLine3],
	-- 	[AddressLine4],
	-- 	[AddressLine5],
	-- 	[City],
	-- 	[State],
	-- 	[Country],
	-- 	[ZipCode],
	-- 	[System]
	-- 	)
	-- SELECT DISTINCT
	-- 	LTRIM(RTRIM(InsuredName)) COLLATE Latin1_General_CI_AI [CompanyLegalName],
	-- 	LTRIM(RTRIM( CAST(id AS NVARCHAR) + '_' + CASE [Source]
    --                  WHEN 'AORTA-Gravity Claims' THEN 'AORTA_GC'
    --                  WHEN 'AORTA-Gravity Policy Premium' THEN 'AORTA_GPP'
    --                  WHEN 'AORTA-Gravity Terrorism Premium' THEN 'AORTA_GTP'
    --                  WHEN 'AORTA-International - Claims' THEN 'AORTA_IC'
    --                  WHEN 'AORTA-International - Risk - Casualty' THEN 'AORTA_IRC'
    --                  WHEN 'AORTA-International - Risk - DirectorsAndOfficers' THEN 'AORTA_IRDAO'
    --                  WHEN 'AORTA-International - Risk - ErrorsAndOmissions' THEN 'AORTA_IREAO'
    --                  WHEN 'AORTA-International - Risk - Property' THEN 'AORTA_IRP'
    --                  WHEN 'AORTA-International Casualty' THEN 'AORTA_IC'
    --                  WHEN 'AORTA-International Claims V2' THEN 'AORTA_ICV2'
    --                  WHEN 'AORTA-International Directors And Officers' THEN 'AORTA_IDAO'
    --                  WHEN 'AORTA-International Errors And Omissions' THEN 'AORTA_IEAO'
    --                  WHEN 'AORTA-International Marine' THEN 'AORTA_IM'
    --                  WHEN 'AORTA-International Property Feed' THEN 'AORTA_IPF'
	-- 				 END)) COLLATE Latin1_General_CI_AI [CompanyCode],
	-- 	'' COLLATE Latin1_General_CI_AI [AddressLine1],
	-- 	'' COLLATE Latin1_General_CI_AI [AddressLine2],
	-- 	'' COLLATE Latin1_General_CI_AI [AddressLine3],
	-- 	'' COLLATE Latin1_General_CI_AI [AddressLine4],
	-- 	'' COLLATE Latin1_General_CI_AI [AddressLine5],
	-- 	'' COLLATE Latin1_General_CI_AI [City],
	-- 	'' COLLATE Latin1_General_CI_AI [State],
	-- 	REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(Country)), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' ') COLLATE Latin1_General_CI_AI [Country],
	-- 	'' COLLATE Latin1_General_CI_AI [ZipCode],
	-- 	LTRIM(RTRIM([Source])) COLLATE Latin1_General_CI_AI [System]
    --  FROM    ( SELECT DISTINCT
    --                         MIN(Id) AS ID ,
    --                         [Insured] InsuredName ,
    --                         'United Kingdom' AS Country ,
    --                         'AORTA-' + feed.FeedTypeName AS [Source]
    --               FROM      [EDW_PREPROD].[aorta].[GravityPolicyPremium] risk
    --                         INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  WHERE		risk.[Expiry Date] >= GETDATE()
    --               GROUP BY  risk.Insured ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(Id) AS ID ,
    --                         [Insured] ,
    --                         'United Kingdom' AS Country ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].GravityTerrorismPremium risk
    --                         INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  WHERE		risk.[Expiry Date] >= GETDATE()
    --               GROUP BY  risk.Insured ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(Id) AS ID ,
    --                         FullNameOrCompanyName ,
    --                         'United Kingdom' AS Country ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].GravityClaims risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  WHERE		risk.[ClaimStatus] NOT IN ('Closed','Finalised')
    --               GROUP BY  risk.FullNameOrCompanyName ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.LossLocation) AS Country ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].InternationalClaims risk
    --               JOIN		[EDW_PREPROD].[aorta].v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.LossLocation
	-- 			  WHERE		risk.[ClaimStatus] NOT IN ('Closed','Finalised')
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.LossLocation) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(Id) AS ID ,
    --                         InsuredName ,
    --                         '' AS Country ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].InternationalPolicyPremium risk
    --                         INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) Country ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].[InternationalRiskCasualty] risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) Country,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].InternationalRiskDirectorsAndOfficers risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions] risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].[InternationalRiskMarine] risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
	-- 			  WHERE		risk.[ExipryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].[InternationalRiskProperty] risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --               UNION ALL
    --               SELECT DISTINCT
    --                         MIN(risk.[Id]) AS ID ,
    --                         InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[LocationCountry]) ,
    --                         'AORTA-' + feed.FeedTypeName Source
    --               FROM      [EDW_PREPROD].[aorta].InternationalRiskSmallMediumEnterprises risk
    --               JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
	-- 			  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.[LocationCountry]
	-- 			  WHERE		risk.[ExpiryDate] >= GETDATE()
    --               GROUP BY  risk.InsuredName ,
    --                         ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[LocationCountry]) ,
    --                         'AORTA-' + feed.FeedTypeName
    --             ) x

--------------------------------------------------------------------------------
-- VIPR --Removed from SGP Process
--------------------------------------------------------------------------------
-- 2022-03-08 SAS SD-171111 Added
--------------------------------------------------------------------------------
--WITH cte_main
--AS (
--   -----------------------------------------------------------------------------
--   SELECT -- Insured
--       -------------------------------------------------------------------------
--       LTRIM(RTRIM(REPLACE(InsuredOrReinsuredIfReinsurance_FullNameLastNameOrCompanyName, ',', '')))COLLATE Latin1_General_CI_AI AS 'CompanyLegalName',
--       -------------------------------------------------------------------------
--       CAST('VIPR_' + REPLACE(LTRIM(RTRIM(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(InsuredOrReinsuredIfReinsurance_FullNameLastNameOrCompanyName,'Ã†', 'AE'), ':', ''), '@', ''), '+', ''), '#', ''), '%', ''),--
--	   '\', ''), '!', ''), '=', ''), 'Â¨', ''), 'Â¸', ''), 'â€', ''), '*', ''), '{', ''), '}', ''),--
--	   ']', ''), '[', ''), 'Â´', ''), 'Ã' COLLATE Latin1_general_CI_AS, 'D'), 'Å“', 'oe'), 'Â»', ''), 'Â«', ''), 'Â°', ''), '<', ''),--
--	   '>', ''), ';', ' '), '''', ' '), CHAR(145), ' '), CHAR(146), ' '), '?', ' '), '`', ' '), '"', ' '), '-', ' '),--
--	   '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''),--
--	   CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')--
--	   )), ' ', '_') COLLATE SQL_Latin1_General_CP1253_CI_AI AS VARCHAR(120)) COLLATE Latin1_General_CI_AI AS 'CompanyCode',
--       -------------------------------------------------------------------------
--       NULLIF(LEFT(LTRIM(RTRIM(REPLACE(InsuredOrReinsured_FurtherDetails_Address, ',', ''))), 256), '') COLLATE Latin1_General_CI_AI AS 'AddressLine1',
--       NULLIF(SUBSTRING(LTRIM(RTRIM(REPLACE(InsuredOrReinsured_FurtherDetails_Address, ',', ''))), 257, 256), '') COLLATE Latin1_General_CI_AI AS 'AddressLine2',
--       NULLIF(SUBSTRING(LTRIM(RTRIM(REPLACE(InsuredOrReinsured_FurtherDetails_Address, ',', ''))), 513, 256), '') COLLATE Latin1_General_CI_AI AS 'AddressLine3',
--       NULLIF(SUBSTRING(LTRIM(RTRIM(REPLACE(InsuredOrReinsured_FurtherDetails_Address, ',', ''))), 769, 256), '') COLLATE Latin1_General_CI_AI AS 'AddressLine4',
--       NULLIF(SUBSTRING(LTRIM(RTRIM(REPLACE(InsuredOrReinsured_FurtherDetails_Address, ',', ''))), 1025, 256), '') COLLATE Latin1_General_CI_AI AS 'AddressLine5',
--       -------------------------------------------------------------------------
--       NULL AS 'City',
--       InsuredOrReinsuredIfReinsurance_CountrySub_Division_StateProvinceTerritoryCantonEtc COLLATE Latin1_General_CI_AI AS 'State',
--       InsuredOrReinsuredIfReinsurance_Country COLLATE Latin1_General_CI_AI AS 'Country',
--       InsuredOrReinsured_FurtherDetails_PostcodeZipCodeOrSimilar AS 'ZipCode',
--       -------------------------------------------------------------------------
--       'VIPR' AS 'System',
--       RiskDetails_RiskInceptionDate AS 'Source_Date'
--   -----------------------------------------------------------------------------
--   FROM AW_SRC.VIPR_Warehouse.Bordereaux_Premium_Combined
--   -----------------------------------------------------------------------------
--   WHERE RiskDetails_RiskExpiryDate > GETDATE()
--   -----------------------------------------------------------------------------
--   UNION ALL
--   -----------------------------------------------------------------------------
--   SELECT -- Coverholder
--       -------------------------------------------------------------------------
--       LTRIM(RTRIM(REPLACE(Coverholder_CoverholderName, ',', '')))COLLATE Latin1_General_CI_AI AS 'Coverholder_CoverholderName',
--       ------------------------------------------------------------------------
--       CAST('VIPR_' + REPLACE(LTRIM(RTRIM(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(Coverholder_CoverholderName,'Ã†', 'AE'), ':', ''), '@', ''), '+', ''), '#', ''), '%', ''),--
--	   '\', ''), '!', ''), '=', ''), 'Â¨', ''), 'Â¸', ''), 'â€', ''), '*', ''), '{', ''), '}', ''),--
--	   ']', ''), '[', ''), 'Â´', ''), 'Ã' COLLATE Latin1_general_CI_AS, 'D'), 'Å“', 'oe'), 'Â»', ''), 'Â«', ''), 'Â°', ''), '<', ''),--
--	   '>', ''), ';', ' '), '''', ' '), CHAR(145), ' '), CHAR(146), ' '), '?', ' '), '`', ' '), '"', ' '), '-', ' '),--
--	   '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''),--
--	   CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')--
--	   )), ' ', '_') COLLATE SQL_Latin1_General_CP1253_CI_AI AS VARCHAR(120)) COLLATE Latin1_General_CI_AI AS 'CompanyCode',
--------------------------------------------------------------------------
--       NULL AS 'AddressLine1',
--       NULL AS 'AddressLine2',
--       NULL AS 'AddressLine3',
--       NULL AS 'AddressLine4',
--       NULL AS 'AddressLine5',
--       -------------------------------------------------------------------------
--       NULL AS 'City',
--       NULL AS 'State',
--       NULL AS 'Country',
--       NULL AS 'ZipCode',
--       -------------------------------------------------------------------------
--       'VIPR' AS 'System',
--       RiskDetails_RiskInceptionDate AS 'Source_Date'
--   -----------------------------------------------------------------------------
--   FROM AW_SRC.VIPR_Warehouse.Bordereaux_Premium_Combined
--   -----------------------------------------------------------------------------
--   WHERE InsuredOrReinsuredIfReinsurance_FullNameLastNameOrCompanyName <> Coverholder_CoverholderName
--         AND RiskDetails_RiskExpiryDate > GETDATE()
--   -----------------------------------------------------------------------------
--   UNION ALL
--   -----------------------------------------------------------------------------
--   SELECT -- Claimant
--       -------------------------------------------------------------------------
--       LTRIM(RTRIM(REPLACE(ClaimDetails_ClaimantName, ',', '')))COLLATE Latin1_General_CI_AI AS 'CompanyLegalName',
--       -------------------------------------------------------------------------
--       CAST('VIPR_' + REPLACE(LTRIM(RTRIM(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--	   REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(--
--       REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ClaimDetails_ClaimantName,'Ã†', 'AE'), ':', ''), '@', ''), '+', ''), '#', ''), '%', ''),--
--	   '\', ''), '!', ''), '=', ''), 'Â¨', ''), 'Â¸', ''), 'â€', ''), '*', ''), '{', ''), '}', ''),--
--	   ']', ''), '[', ''), 'Â´', ''), 'Ã' COLLATE Latin1_general_CI_AS, 'D'), 'Å“', 'oe'), 'Â»', ''), 'Â«', ''), 'Â°', ''), '<', ''),--
--	   '>', ''), ';', ' '), '''', ' '), CHAR(145), ' '), CHAR(146), ' '), '?', ' '), '`', ' '), '"', ' '), '-', ' '),--
--	   '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''),--
--	   CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' ')--
--	   )), ' ', '_') COLLATE SQL_Latin1_General_CP1253_CI_AI AS VARCHAR(120)) COLLATE Latin1_General_CI_AI AS 'CompanyCode',       -------------------------------------------------------------------------
--       /*ClaimantAddress_ClaimantAddress*/
--       NULL AS 'AddressLine1',
--       NULL AS 'AddressLine2',
--       NULL AS 'AddressLine3',
--       NULL AS 'AddressLine4',
--       NULL AS 'AddressLine5',
--       -------------------------------------------------------------------------
--       NULL AS 'City',
--       NULL AS 'State',
--       /*ClaimantAddress_ClaimantCountry*/
--       NULL AS 'Country',
--       /*ClaimantAddress_ClaimantPostcode*/
--       NULL AS 'ZipCode',
--       -------------------------------------------------------------------------
--       'VIPR' AS 'System',
--       ClaimDetails_DateClaimMade AS 'Source_Date'
--   -----------------------------------------------------------------------------
--   FROM AW_SRC.VIPR_Warehouse.Bordereaux_LloydsClaim
--   -----------------------------------------------------------------------------
--   WHERE
--       -------------------------------------------------------------------------
--       InsuredDetails_FullNameOrCompanyName <> '---'
--       AND ISNUMERIC(InsuredDetails_FullNameOrCompanyName) = 0
--       AND ClaimDetails_ClaimStatus NOT IN ( 'Closed', 'C', 'File Closed', 'Declined', 'Withdrawn', 'Duplicate', 'CLOSE', 'Resolved', 'Re-closed', 'Closed this month' )
----------------------------------------------------------------------------------
--),
--cte_final
--AS (
--   -----------------------------------------------------------------------------
--   SELECT
--       -------------------------------------------------------------------------
--       ROW_NUMBER() OVER (PARTITION BY LEFT(src.CompanyCode, 256)
--ORDER BY src.Source_Date) AS 'PartitionRowNumber', --
--       LEFT(src.CompanyCode, 256) AS 'NewCompanyCode',
--	   ISNULL(ctry.[Name] COLLATE Latin1_General_CI_AI, src.country) AS 'NewCountry',
--       src.*
--   -----------------------------------------------------------------------------
--   FROM cte_main AS src
--       -------------------------------------------------------------------------
--       LEFT JOIN MDS.mdm.Country AS ctry
--           ON ctry.[ISO Alpha-2 Code] = src.country
--   -----------------------------------------------------------------------------
--   WHERE
--       -------------------------------------------------------------------------
--       src.CompanyLegalName NOT IN ( '---', '' )
--       AND ISNUMERIC(src.CompanyLegalName) = 0
--       AND src.CompanyCode <> 'VIPR_'
----------------------------------------------------------------------------------
--)
----------------------------------------------------------------------------------
--INSERT INTO dbo.OFAC_UNION_SGP_detail_temp (
--    ----------------------------------------------------------------------------
--    [CompanyLegalName],
--    [CompanyCode],
--    [AddressLine1],
--    [AddressLine2],
--    [AddressLine3],
--    [AddressLine4],
--    [AddressLine5],
--    [City],
--    [State],
--    [Country],
--    [ZipCode],
--    [System]
----------------------------------------------------------------------------------
--)
----------------------------------------------------------------------------------
--SELECT [CompanyLegalName],
--    [NewCompanyCode] AS 'CompanyCode',
--    [AddressLine1],
--    [AddressLine2],
--    [AddressLine3],
--    [AddressLine4],
--    [AddressLine5],
--    [City],
--    [State],
--    [NewCountry] AS 'Country',
--    [ZipCode],
--    [System]
--FROM cte_final
--WHERE PartitionRowNumber = 1
--ORDER BY 1,
--    2
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
	-- SUN --Removed from SGP Process
--------------------------------------------------------------------------------
	--INSERT INTO dbo.OFAC_UNION_SGP_detail_temp 
	--	(
	--	[CompanyLegalName],
	--	[CompanyCode],
	--	[AddressLine1],
	--	[AddressLine2],
	--	[AddressLine3],
	--	[AddressLine4],
	--	[AddressLine5],
	--	[City],
	--	[State],
	--	[Country],
	--	[ZipCode],
	--	[System]
	--	)
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('ASC_' + '' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[ASC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--	SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('AUC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[AUC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('BDA_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[BDA_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('BHC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[BHC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('EUC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[EUC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('IHC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[IHC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('LYC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[LYC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('NRC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[NRC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('SWC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[SWC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('UDN_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[UDN_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('USC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[USC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('UVC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[UVC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('AHC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[AHC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--UNION
	--SELECT DISTINCT
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', ''))) COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
	--	LTRIM(RTRIM('APC_' + [ADDR_CODE])) COLLATE Latin1_General_CI_AI AS CompanyCode,
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine1],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine2],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine3],
	--	LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', ''))) COLLATE Latin1_General_CI_AI AS [AddressLine4],
	--	'' COLLATE Latin1_General_CI_AI AS [AddressLine5],
	--	[TOWN_CITY] COLLATE Latin1_General_CI_AI AS [City],
	--	[STATE] COLLATE Latin1_General_CI_AI AS [State],
	--	[COUNTRY] COLLATE Latin1_General_CI_AI AS [Country],
	--	[POST_CODE] COLLATE Latin1_General_CI_AI AS [ZipCode],
	--	'SUN' COLLATE Latin1_General_CI_AI AS [System]
	--FROM [AW_SRC].[sun].[APC_ADDR]
	---- 15 days delta after initial full load
	--WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	--AND [COUNTRY] IN('SGP','Singapore','SG')
	--;

----------------------------------------------------------------------------
-- Rulebook
----------------------------------------------------------------------------
-- 2021-12-13 SAS SD-157388 OBS1461 - Rulebook does not currently feed
--                                    into Compliance Link
-- 2022-03-02 SAS SD-179990 Only load the current broker/insured info for a 
--                given quote to Compliance Link, using CurrentRecordEntryID
----------------------------------------------------------------------------
WITH cte_current
AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY QuoteReference ORDER BY LastUpdatedDate DESC) AS PartitionRowNumber FROM AW_SRC.rulebook.PolicyDetail)
----------------------------------------------------------------------------
INSERT INTO dbo.OFAC_UNION_SGP_detail_temp
(
    ------------------------------------------------------------------------
    [CompanyLegalName],
    [CompanyCode],
    [AddressLine1],
    [AddressLine2],
    [AddressLine3],
    [AddressLine4],
    [AddressLine5],
    ------------------------------------------------------------------------
    [City],
    [State],
    [Country],
    ------------------------------------------------------------------------
    [ZipCode],
    [System]
----------------------------------------------------------------------------
)
----------------------------------------------------------------------------
-- Broker
----------------------------------------------------------------------------
SELECT DISTINCT
    ------------------------------------------------------------------------
    LTRIM(RTRIM(REPLACE(brk.BE_NAME, ',', '')))COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
    LTRIM(RTRIM('RB_' + '' + pol.BrokerCode))COLLATE Latin1_General_CI_AI AS CompanyCode,
    LTRIM(RTRIM(REPLACE(brk.BRKR_ADDR_LN_1, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine1],
    LTRIM(RTRIM(REPLACE(brk.BRKR_ADDR_LN_2, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine2],
    LTRIM(RTRIM(REPLACE(brk.BRKR_ADDR_LN_3, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine3],
    LTRIM(RTRIM(REPLACE(brk.BRKR_ADDR_LN_4, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine4],
    LTRIM(RTRIM(REPLACE(brk.BRKR_ADDR_LN_5, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine5],
    ------------------------------------------------------------------------
    brk.BRKR_ADDR_LN_3 COLLATE Latin1_General_CI_AI AS [City],
    brk.BRKR_ST COLLATE Latin1_General_CI_AI AS [State],
    brk.BRKR_CTRY COLLATE Latin1_General_CI_AI AS [Country],
    brk.BRKR_POSTAL_CD COLLATE Latin1_General_CI_AI AS [ZipCode],
    ------------------------------------------------------------------------
    'Rulebook' COLLATE Latin1_General_CI_AI AS [System]
----------------------------------------------------------------------------
FROM AW_SRC.rulebook.[Policy] AS pol
    ------------------------------------------------------------------------
    JOIN cte_current AS pd
        ON pd.RecordEntryId = pol.RecordEntryId
           AND pd.PartitionRowNumber = 1
    ------------------------------------------------------------------------
    JOIN EDW_PREPROD.dbo.ATT_BRKR_EDW AS brk
        ON brk.BRKR_CD = pol.BrokerCode COLLATE Latin1_General_CI_AI
	
----------------------------------------------------------------------------
WHERE
    ------------------------------------------------------------------------
    pd.status NOT IN ( 'Backed-Out', 'Booked', 'Bound', 'Cancelled', 'Correction' )
    AND pd.Expiry > GETDATE()
    AND ISNULL(pd.QuoteValidUntil, '2999-12-31') > GETDATE()
	AND pol.BRANCH IN('AWAC Singapore'
					 ,'AWAC Singapore Astra')
----------------------------------------------------------------------------
UNION ALL
----------------------------------------------------------------------------
-- Insured
----------------------------------------------------------------------------
SELECT DISTINCT
    ------------------------------------------------------------------------
    LTRIM(RTRIM(REPLACE(ins.[Name], ',', '')))COLLATE Latin1_General_CI_AI AS [CompanyLegalName],
    ------------------------------------------------------------------------
    'RB_' + REPLACE(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ins.[Name], '-', ' '), '&', ' '), '.', ' '), ',', ''), '/', ' '), '-', ' '), '|', ' '), CHAR(128), ''), CHAR(147), ''), CHAR(153), ''), CHAR(160), ''), CHAR(194), ''), CHAR(195), ' '), CHAR(226), ''), CHAR(227), ''), '(', ' '), ')', ' '), '  ', ' '), '  ', ' '))), ' ', '_')COLLATE Latin1_General_CI_AI AS CompanyCode,
    ------------------------------------------------------------------------
    LTRIM(RTRIM(REPLACE(ins.AddressLine1, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine1],
    LTRIM(RTRIM(REPLACE(ins.AddressLine2, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine2],
    LTRIM(RTRIM(REPLACE(ins.AddressLine3, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine3],
    LTRIM(RTRIM(REPLACE(ins.City, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine4],
    LTRIM(RTRIM(REPLACE(ins.Region, ',', '')))COLLATE Latin1_General_CI_AI AS [AddressLine5],
    ------------------------------------------------------------------------
    ins.City COLLATE Latin1_General_CI_AI AS [City],
    ins.[State] COLLATE Latin1_General_CI_AI AS [State],
    ins.CountryThreeDigitCode COLLATE Latin1_General_CI_AI AS [Country],
    ins.Postcode COLLATE Latin1_General_CI_AI AS [ZipCode],
    ------------------------------------------------------------------------
    'Rulebook' COLLATE Latin1_General_CI_AI AS [System]
----------------------------------------------------------------------------
FROM AW_SRC.rulebook.Insured AS ins
    ------------------------------------------------------------------------
    JOIN cte_current AS pd
        ON pd.RecordEntryId = ins.RecordEntryId
           AND pd.PartitionRowNumber = 1

	INNER JOIN  dbo.ATT_ASSRD_EDW assrd
	on ins.name = assrd.be_name collate Latin1_General_CI_AI
	INNER JOIN [dbo].[MAP_POLICY_DIRECT] p 
	ON assrd.BE_ID = p.ASSRD

----------------------------------------------------------------------------
WHERE
    ------------------------------------------------------------------------
    pd.status NOT IN ( 'Backed-Out', 'Booked', 'Bound', 'Cancelled', 'Correction' )
    AND pd.Expiry > GETDATE()
    AND ISNULL(pd.QuoteValidUntil, '2999-12-31') > GETDATE()
	AND BRANCH_NAME IN('AWAC Singapore'
					  ,'AWAC Singapore Astra');
    ----------------------------------------------------------------------------
	-- Insert into dbo.OFAC_UNION_SGP_temp
    ----------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP_temp
		(
			[CompanyLegalName],
			[CompanyCode],
			[AddressLine1],
			[AddressLine2],
			[AddressLine3],
			[AddressLine4],
			[AddressLine5],
			[City],
			[State],
			[Country],
			[ZipCode],
			[System],
			[IsActive],
			[HashValue]
		)
	SELECT
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System],
		[IsActive],
		SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1', (
									CAST(ISNULL([CompanyLegalName], 0) AS VARCHAR(10)) +
									CAST(ISNULL([CompanyCode], 0) AS VARCHAR(10)) +
									CAST(ISNULL([AddressLine1], 0) AS VARCHAR(10)) +
									CAST(ISNULL([AddressLine2], 0) AS VARCHAR(10)) +
									CAST(ISNULL([AddressLine3], 0) AS VARCHAR(10)) +
									CAST(ISNULL([AddressLine4], 0) AS VARCHAR(10)) +
									CAST(ISNULL([AddressLine5], 0) AS VARCHAR(10)) +
									CAST(ISNULL([City], 0) AS VARCHAR(10)) +
									CAST(ISNULL([State], 0) AS VARCHAR(10)) +
									CAST(ISNULL([Country], 0) AS VARCHAR(10)) +
									CAST(ISNULL([ZipCode], 0) AS VARCHAR(10)) +
									CAST(ISNULL([System], 0) AS VARCHAR(10))
										))), 3, 32) COLLATE Latin1_General_CI_AI AS HashValue
	FROM (
		SELECT
			MAX(CONVERT(NVARCHAR(256), REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([CompanyLegalName], 'Uncoded'), ''))),',',''))) COLLATE Latin1_General_CI_AI [CompanyLegalName],
			CONVERT(NVARCHAR(256), LTRIM(RTRIM([CompanyCode]))) COLLATE Latin1_General_CI_AI [CompanyCode],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([AddressLine1], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [AddressLine1],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([AddressLine2], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [AddressLine2],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([AddressLine3], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [AddressLine3],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([AddressLine4], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [AddressLine4],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([AddressLine5], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [AddressLine5],
			MAX(CONVERT(VARCHAR(20), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([City], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [City],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([State], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [State],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([Country], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [Country],
			MAX(CONVERT(NVARCHAR(256), REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(ISNULL(NULLIF([ZipCode], 'Uncoded'), ''))), CHAR(9), ' '), CHAR(10), ' '), CHAR(13), ' '),',',' '))) COLLATE Latin1_General_CI_AI [ZipCode],
			CONVERT(VARCHAR(20), [System]) COLLATE Latin1_General_CI_AI [System],
			[IsActive] = CONVERT(BIT, 1)
		FROM dbo.OFAC_UNION_SGP_detail_temp t1
		GROUP BY	t1.[CompanyCode],
					t1.[System]
		) x;

    ----------------------------------------------------------------------------
	-- Insert into dbo.OFAC_UNION_SGP
    ----------------------------------------------------------------------------
	INSERT INTO dbo.OFAC_UNION_SGP
		(
			[CompanyLegalName],
			[CompanyCode],
			[AddressLine1],
			[AddressLine2],
			[AddressLine3],
			[AddressLine4],
			[AddressLine5],
			[City],
			[State],
			[Country],
			[ZipCode],
			[System],
			[IsActive],
			[HashValue]
		)
	SELECT
		[CompanyLegalName],
		[CompanyCode],
		[AddressLine1],
		[AddressLine2],
		[AddressLine3],
		[AddressLine4],
		[AddressLine5],
		[City],
		[State],
		[Country],
		[ZipCode],
		[System],
		[IsActive],
		[HashValue]
	FROM (
		MERGE EDW_PREPROD.dbo.OFAC_UNION_SGP t
		USING dbo.OFAC_UNION_SGP_temp s
			ON t.CompanyCode = s.CompanyCode
				AND t.System = s.System
		WHEN NOT MATCHED 
		        AND s.CompanyCode IS NOT NULL -- SD-203746 ststeedman
			THEN
				INSERT (
					[CompanyLegalName],
					[CompanyCode],
					[AddressLine1],
					[AddressLine2],
					[AddressLine3],
					[AddressLine4],
					[AddressLine5],
					[City],
					[State],
					[Country],
					[ZipCode],
					[System],
					[IsActive],
					[HashValue]
					)
				VALUES (
					s.[CompanyLegalName],
					s.[CompanyCode],
					s.[AddressLine1],
					s.[AddressLine2],
					s.[AddressLine3],
					s.[AddressLine4],
					s.[AddressLine5],
					s.[City],
					s.[State],
					s.[Country],
					s.[ZipCode],
					s.[System],
					s.[IsActive],
					s.[HashValue]
					)
		WHEN MATCHED
			AND (t.HashValue <> s.HashValue OR t.IsActive = 0)  --changed or reactivated
			AND t.IsCurrent = 1
			THEN
				UPDATE
				SET t.ModifyDateTime = GETDATE(),
					t.IsCurrent = 0
		WHEN NOT MATCHED BY SOURCE
			AND t.IsCurrent = 1
			AND t.IsActive = 1
			THEN
				UPDATE
				SET t.ModifyDateTime = GETDATE(),
					t.IsActive = 0
		OUTPUT $ACTION Action_Out,
			s.[CompanyLegalName],
			s.[CompanyCode],
			s.[AddressLine1],
			s.[AddressLine2],
			s.[AddressLine3],
			s.[AddressLine4],
			s.[AddressLine5],
			s.[City],
			s.[State],
			s.[Country],
			s.[ZipCode],
			s.[System],
			s.[IsActive],
			s.[HashValue]
		) AS MERGE_OUT
	WHERE MERGE_OUT.Action_Out = 'UPDATE'
		AND NOT MERGE_OUT.[IsActive] IS NULL;

	-- EDW-6392: SUN suppliers cannot be deactivated
	-- Robert Chamberlain removed as we do not pull any SUN for SGP
	--UPDATE dbo.OFAC_UNION_SGP
	--SET [Isactive] = 1
	--WHERE [System] = 'SUN';

	/*Gather info for etl_controller*/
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

