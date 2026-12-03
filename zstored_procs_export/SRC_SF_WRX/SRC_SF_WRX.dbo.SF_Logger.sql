-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_Logger

CREATE PROCEDURE [dbo].[SF_Logger]
	@SPName sysname,
	@Status nvarchar(20),
	@Message nvarchar(max)
AS
--If you want to enable logging, see the DBAmp Doc for the DBAmp Performance Package
return 0
