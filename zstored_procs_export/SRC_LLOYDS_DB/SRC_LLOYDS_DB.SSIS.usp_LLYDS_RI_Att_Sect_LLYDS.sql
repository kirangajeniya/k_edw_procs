-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Att_Sect_LLYDS




CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Att_Sect_LLYDS]


AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RI_Att_Sect_LLYDS
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\11_RI_ATT_SECT_LLYDS.sql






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

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Sect_LLYDS'


SET @vsPrintMessage = 'delete existing RI Darwin rows from ATT_PLCY_SECT_EDW ...'
DELETE FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_LLYDS WHERE BE_ID LIKE 'LRI%'


SET @vsPrintMessage = 'INSERT INTO ATT_PLCY_SECT_LLYDS ...'

--INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_LLYDS

INSERT INTO EDW_PREPROD.DBO.ATT_PLCY_SECT_LLYDS (BE_ID,START_DATE,END_DATE,BE_NAME,PLCY_SECT_CD,MSTR_PLCY_CD,SECT_STAT,SECT_TYPE,PLCY_CD) 

SELECT
BE_ID			= SectionCode,
START_DATE	= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME		= SectionName,
PLCY_SECT_CD	= SectionCode,--policycode,
MSTR_PLCY_CD	= SectionCode,--policycode,
SECT_STAT		= sectionstatus,
SECT_TYPE		= sectiontype,
PLCY_CD		= Policycode
FROM edw_staging.dbo.stg_cbe_section_LLYDS_ri



SET @vsPrintMessage = 'INSERT INTO ATT_PLCY_SECT_LLYDS ... Done'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Sect_LLYDS' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















