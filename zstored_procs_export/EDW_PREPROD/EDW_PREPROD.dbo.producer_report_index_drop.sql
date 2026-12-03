-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: producer_report_index_drop

CREATE PROC [dbo].[producer_report_index_drop]
AS 
    BEGIN  


IF EXISTS (select * from EDW_PREPROD.dbo.sysindexes where name = 'DROP_ME_1' AND id=object_id('EDW_PREPROD.dbo.MAP_POLICY_DIRECT'))
DROP INDEX DROP_ME_1 ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT

IF EXISTS (select * from EDW_PREPROD.dbo.sysindexes where name = 'DROP_ME_2' AND id=object_id('EDW_PREPROD.dbo.MAP_POLICY_DIRECT'))
DROP INDEX DROP_ME_2 ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT

IF EXISTS (select * from EDW_PREPROD.dbo.sysindexes where name = 'DROP_ME_3' AND id=object_id('EDW_PREPROD.dbo.MAP_POLICY_DIRECT'))
DROP INDEX DROP_ME_3 ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT


END 