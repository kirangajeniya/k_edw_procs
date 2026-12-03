-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Map_Policy_Direct_LLYDS_Create_Indexes





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [SSIS].[usp_LLYDS_Map_Policy_Direct_LLYDS_Create_Indexes]
AS
BEGIN
	
SET NOCOUNT ON

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_Map_Policy_Direct_LLYDS_Create_Indexes'


IF NOT EXISTS (select * from EDW_PREPROD.dbo.sysindexes where name = 'UCL_MAP_POLICY_DIRECT_LLYDS_BE_ID' AND id=object_id('EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS'))
CREATE UNIQUE CLUSTERED INDEX UCL_MAP_POLICY_DIRECT_LLYDS_BE_ID ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS (BE_ID)


IF NOT EXISTS (select * from EDW_PREPROD.dbo.sysindexes where name = 'NCL_MAP_POLICY_DIRECT_LLYDS_PLCY_NBR' AND id=object_id('EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS'))
CREATE NONCLUSTERED INDEX NCL_MAP_POLICY_DIRECT_LLYDS_PLCY_NBR ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT_LLYDS (PLCY_NBR)

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_Map_Policy_Direct_LLYDS_Create_Indexes' 


SET NOCOUNT OFF

END




