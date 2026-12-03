-- Database: ReportRunner
-- Schema: dbo
-- Procedure: spGetParameters


CREATE PROC [dbo].[spGetParameters]
AS
Begin
SELECT TOP 1
	  [varMTD]
      ,[varMPTD]
      ,[varPM2TD]
      ,[varYTD]
      ,[varITD]
      ,[varLDOM]
      ,[varFDOM]
  FROM [ReportRunner].[dbo].[AppSettings]

  END 

