-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Att_Mstr_Plcy_LLYDS





CREATE PROCEDURE [SSIS].[usp_LLYDS_Att_Mstr_Plcy_LLYDS]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_llyds_ATT_MSTR_PLCY_llyds
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\LLYDS\10_ATT_MSTR_PLCY_LLYDS.sql

*              
* 
*			
* Created By: fgacer
* Created On: 07/24/2009
* Modified by: 09/09/2009: Added COALESCE to PLCY_SD_AREA_3_CD

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_Att_Mstr_Plcy_LLYDS'


SET @vsPrintMessage = 'Delete exiting rows from ATT_MSTR_PLCY_llyds...'
TRUNCATE TABLE EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS


	SET @vsPrintMessage = 'Insert into ATT_MSTR_PLCY_LLYDS...'
-- select * from EDW_PREPROD.dbo.ATT_MSTR_PLCY
-- order by 5

SET @vsPrintMessage = 'Insert policy...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD , PLEVEL)
SELECT 
 BE_ID			= PolicyCode,
 START_DATE		= '1753-01-01 00:00:00.000',
 END_DATE		= '9999-12-31 00:00:00.000',
 BE_NAME		= PolicyName,
 MSTR_PLCY_CD	= PolicyCode,
 PLEVEL			= 'Policy'
FROM EDW_Staging.dbo.Stg_cbe_policy_llyds




SET @vsPrintMessage = 'Insert section...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD , PLEVEL)
SELECT
 BE_ID			= SectionCode,
 START_DATE		= '1753-01-01 00:00:00.000',
 END_DATE		= '9999-12-31 00:00:00.000',
 BE_NAME		= SectionName,
 MSTR_PLCY_CD	= SectionCode,
 PLEVEL			= 'Section'
FROM EDW_Staging.dbo.Stg_cbe_section_llyds

SET @vsPrintMessage = 'Insert section detail...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_llyds
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD , PLEVEL)
SELECT 
BE_ID			= SectionDetailCode,
START_DATE		= '1753-01-01 00:00:00.000',
END_DATE		= '9999-12-31 00:00:00.000',
BE_NAME			= SectionDetailName,
MSTR_PLCY_CD	= SectionDetailCode,
PLEVEL			= 'SectionDetail'
from EDW_Staging.dbo.Stg_cbe_sectiondetail_llyds

SET @vsPrintMessage = 'Insert COV...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD , PLEVEL)
SELECT 
 BE_ID			= CoverageCode,
 START_DATE		= '1753-01-01 00:00:00.000',
 END_DATE		= '9999-12-31 00:00:00.000',
 BE_NAME		= coverageName,
 MSTR_PLCY_CD	= CoverageCode,
 PLEVEL			= 'Coverage'
FROM EDW_Staging.dbo.Stg_cbe_coverage_llyds

SET @vsPrintMessage = 'done.'

SET @vsPrintMessage = 'Insert blank...'
INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD , PLEVEL)
values(
 '$NOOID',
 '1753-01-01 00:00:00.000',
 '9999-12-31 00:00:00.000',
 'Not classified at this level',
 'Not classified at this level' ,
 'Not classified at this level'
)


SET @vsPrintMessage = 'done.'
-- FINAL INSERT
-- select count(0) from EDW_PREPROD.dbo.ATT_MSTR_PLCY_llyds -- 1365030

-- select count(0) from EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW where left(be_id,1) = 'D'

-- delete from EDW_PREPROD.dbo.ATT_MSTR_PLCY where left(be_id,1) = 'D'
-- 
---- Commented out fgacer for further enhacement 
--SET @vsPrintMessage = 'dropping table...'
---if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'ATT_MSTR_PLCY_EDW')
--drop table EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW



---select *
---into EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
---from EDW_PREPROD.dbo.ATT_MSTR_PLCY
---where end_date = '12/31/9999'

/************************************************

Added by rmotiani to avoid possible truncation of data
due to BE_ID which is defined as varchar(10) in EDW_PREPROD.dbo.ATT_MSTR_PLCY
but varchar(30) in ATT_MSTR_PLCY_llyds
*************************************************/

---Added FGACER commented for further enhacement 
/*
ALTER TABLE EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW ALTER COLUMN BE_ID VARCHAR(30)
---ALTER TABLE EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW ALTER COLUMN MSTR_PLCY_CD VARCHAR(30)--not required as MSTR_PLCY_CD is 255

INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD )
select 
 BE_ID,
 START_DATE,
 END_DATE,
 BE_NAME,
 MSTR_PLCY_CD
from EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS llyds
where llyds.be_id <> '$NOOID'

-- exec sp_SQLNotify 'edw@awac.com', 'tom.quinn@awac.com', 'Darwin Notification > 10_MSTR_PLCY', 'Code has completed'
*/

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_Att_Mstr_Plcy_LLYDS' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















