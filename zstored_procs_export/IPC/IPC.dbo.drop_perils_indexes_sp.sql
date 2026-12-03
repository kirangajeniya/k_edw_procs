-- Database: IPC
-- Schema: dbo
-- Procedure: drop_perils_indexes_sp

CREATE PROCEDURE drop_perils_indexes_sp AS

/* This procedure drops all indexes from the IPCRe_Warehouse.dbo.Perils table.  This is done
    for performance reasons on the load of Perils.  */


IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX01_Perils')
	DROP INDEX Perils.IX01_Perils

IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX02_Perils')
	DROP INDEX Perils.IX02_Perils

IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX03_Perils')
	DROP INDEX Perils.IX03_Perils

IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX04_Perils')
	DROP INDEX Perils.IX04_Perils

IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX05_Perils')
	DROP INDEX Perils.IX05_Perils

IF EXISTS (SELECT name FROM sysindexes
	  WHERE name = 'IX06_Perils')
	DROP INDEX Perils.IX06_Perils




