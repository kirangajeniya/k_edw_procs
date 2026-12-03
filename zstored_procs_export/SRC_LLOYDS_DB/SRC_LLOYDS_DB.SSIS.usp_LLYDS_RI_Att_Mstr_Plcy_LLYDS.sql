-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Att_Mstr_Plcy_LLYDS





CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Att_Mstr_Plcy_LLYDS]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RI_Att_Mstr_Plcy_LLYDS
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\10_RI_ATT_MSTR_PLCY_LLYDS.sql
*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Mstr_Plcy_LLYDS'


-- Change the column size to reflect the Darwin data length for unique key
--ALTER TABLE EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS  ALTER COLUMN BE_ID VARCHAR(30)

----Fgacer 06/14/2010 commented out for Lloyds
SET @vsPrintMessage = 'Insert RI policy...'

DELETE EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS WHERE BE_ID LIKE 'LRI%'


INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD)
SELECT
BE_ID			= Policycode,
START_DATE	= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME		= PolicyName,
MSTR_PLCY_CD  = policycode
FROM EDW_Staging.dbo.Stg_cbe_policy_LLYDS_ri

SET @vsPrintMessage = 'Insert section...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD)
SELECT
BE_ID			= SectionCode,
START_DATE	= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME		= SectionName,
MSTR_PLCY_CD  = SectionCode
FROM EDW_Staging.dbo.Stg_cbe_section_LLYDS_ri



SET @vsPrintMessage = 'Insert section detail...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD)
SELECT
BE_ID			= SectionDetailCode,
START_DATE	= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME		= SectionDetailName,
MSTR_PLCY_CD  = SectionDetailCode
FROM  EDW_Staging.dbo.Stg_cbe_sectiondetail_LLYDS_ri

SET @vsPrintMessage = 'Insert COV...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD )
SELECT
BE_ID			= CoverageCode,
START_DATE	= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME		= coverageName,
MSTR_PLCY_CD  = CoverageCode
--select max(len( CoverageCode))
FROM EDW_Staging.dbo.Stg_cbe_coverage_LLYDS_ri


SET @vsPrintMessage = 'done.'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Mstr_Plcy_LLYDS' 



END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















