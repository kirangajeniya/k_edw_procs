-- Database: Hoovers
-- Schema: dbo
-- Procedure: spClearTables


CREATE  PROC spClearTables
AS
TRUNCATE TABLE dbo.tblCompany
TRUNCATE TABLE dbo.tblHIC
TRUNCATE TABLE dbo.tblCompany
TRUNCATE TABLE dbo.tblCompetitor
TRUNCATE TABLE dbo.tblDirector
TRUNCATE TABLE dbo.tblHIC
TRUNCATE TABLE dbo.tblNAICS
TRUNCATE TABLE dbo.tblOfficer
TRUNCATE TABLE dbo.tblSecondaryHic
TRUNCATE TABLE dbo.tblSIC

