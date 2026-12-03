-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_broker_lookup_tables


CREATE PROCEDURE legacy.usp_load_broker_lookup_tables
AS
BEGIN

--create a subset of map_policy_direct to be used by legacy.load_lookup_broker_group and 

SET NOCOUNT ON 

SELECT 
DISTINCT
        MAP_POLICY_DIRECT.BRKR_NAME  ,
        MAP_POLICY_DIRECT.BRKR_LEGAL_NM  ,
        MAP_POLICY_DIRECT.BRKR_CD  ,
        MAP_POLICY_DIRECT.BRKRGRP_CD  ,
        MAP_POLICY_DIRECT.BRKRGRP_NAME  ,
        MAP_POLICY_DIRECT.HIGHLVL_BRKRGRP_NAME 
INTO    #broker_groups
FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT (NOLOCK) MAP_POLICY_DIRECT
		LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
	
EXEC legacy.usp_load_broker_groups	
EXEC legacy.usp_load_broker_group_broker_names
EXEC legacy.usp_load_brokers
	
DROP TABLE #broker_groups
	
END

