-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_delete_RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY



CREATE PROCEDURE dbo.usp_delete_RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY
AS
BEGIN
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

	DELETE FROM [WHSUSR].[RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY]
	 WHERE [update_datetime] < CAST(DATEADD(DAY, -7, GETDATE()) AS DATE)
	   AND (MONTH([update_datetime]) <> 1 OR NOT DAY([update_datetime]) BETWEEN 1 AND 15)

END