-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_Llyds_Att_Sect_Llyds





CREATE PROCEDURE   [SSIS].[usp_Llyds_Att_Sect_Llyds]  



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_Llyds_ATT_SECT_Llyds
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\11_ATT_SECT_Llyds.sql
*              
* 
*			
* Created By: fgacer
* Created On: 06/02/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_Llyds_Att_Sect_Llyds'


SET @vsPrintMessage = 'Truncate existing rows from   ATT_PLCY_SECT_Llyds   ...'
----delete from   EDW_PREPROD  .  dbo  .  ATT_PLCY_SECT_Llyds  
TRUNCATE TABLE   EDW_PREPROD.dbo.ATT_PLCY_SECT_Llyds  

SET @vsPrintMessage = 'INSERT INTO   ATT_PLCY_SECT_Llyds   ...'
INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_Llyds  
SELECT
  BE_ID  			= SectionCode,
  START_DATE  		= '1753-01-01 00:00:00.000',
  END_DATE  		= '9999-12-31 00:00:00.000',
  BE_NAME  			= SectionName,
  PLCY_SECT_CD  	=  SectionCode,
  MSTR_PLCY_CD  	= SectionCode,
  SECT_STAT  		= sectionstatus,
  SECT_TYPE  		= sectiontype,
  PLCY_CD  			= policycode
from edw_staging.dbo.stg_cbe_section_Llyds

INSERT INTO   EDW_PREPROD  .  dbo  .  ATT_PLCY_SECT_Llyds  
           (  BE_ID  
           ,  START_DATE  
           ,  END_DATE  
           ,  BE_NAME  
           ,  PLCY_SECT_CD  
           ,  MSTR_PLCY_CD  
           ,  SECT_STAT  
           ,  SECT_TYPE  
           ,  PLCY_CD  
)
     VALUES
           ('$NOOID',
           '1753-01-01 00:00:00.000',
           '9999-12-31 00:00:00.000',
           'Not classified at this level',
		   'Not classified at this level',
           'Not classified at this level',
           'Not classified at this level',
           'Not classified at this level',
           'Not classified at this level'
)

SET @vsPrintMessage = 'INSERT INTO   ATT_PLCY_SECT_Llyds   ... Done'

-- final insert
---FGacer commented out for future 

--SET @vsPrintMessage = 'dropping table...'
--if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'ATT_PLCY_SECT_EDW')
--drop table EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW



--select *
--into EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW
--from EDW_PREPROD.dbo.ATT_PLCY_SECT
--where end_date = '12/31/9999'


/************************************************

Added by rmotiani to avoid possible truncation of data
due to BE_ID which is defined as varchar(10) in EDW_PREPROD.dbo.ATT_PLCY_SECT
but varchar(30) in ATT_PLCY_SECT_Llyds
*************************************************/


/* fgacer commented out for further enhancement 
---ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW ALTER COLUMN BE_ID VARCHAR(30)


 SET @vsPrintMessage = 'INSERT INTO   ATT_PLCY_SECT_EDW   ...'
insert into   EDW_PREPROD  .  dbo  .  ATT_PLCY_SECT_EDW  
(  BE_ID  ,  START_DATE  ,   END_DATE  ,   BE_NAME  ,   PLCY_SECT_CD  ,   MSTR_PLCY_CD  ,   SECT_STAT  ,   SECT_TYPE   )
select
  BE_ID  			,
  START_DATE  	,
  END_DATE  		,
  BE_NAME  		,
  PLCY_SECT_CD  	,
  MSTR_PLCY_CD  	,
  SECT_STAT  		,
  SECT_TYPE  		
from   EDW_PREPROD  .  dbo  .  ATT_PLCY_SECT_Llyds   Llyds
where Llyds.BE_ID <> '$NOOID'


*/

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_Llyds_Att_Sect_Llyds' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END



