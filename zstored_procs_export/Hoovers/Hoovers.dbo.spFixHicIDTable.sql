-- Database: Hoovers
-- Schema: dbo
-- Procedure: spFixHicIDTable




CREATE   PROC spFixHicIDTable
AS
SET NOCOUNT ON
SELECT DISTINCT HicID,HicName INTO #Hic FROM tblHIC
TRUNCATE TABLE tblHic
INSERT INTO tblHic SELECT * FROM #Hic
DROP TABLE #Hic
DELETE tblSecondaryHic where SecondaryHicID =''
DELETE tblCompany WHERE CompanyName IS NULL
-- Refresh the indexes on the tables
DBCC DBREINDEX (tblCompany, '', 0)
DBCC DBREINDEX (tblHIC, '', 0)
DBCC DBREINDEX (tblSecondaryHIC, '', 0)
DBCC DBREINDEX (tblCompetitor, '', 0)
DBCC DBREINDEX (tblSIC, '', 0)
DBCC DBREINDEX (tblNAICS, '', 0)
DBCC DBREINDEX (tblOfficer, '', 0)
DBCC DBREINDEX (tblDirector, '', 0)
SET NOCOUNT OFF



