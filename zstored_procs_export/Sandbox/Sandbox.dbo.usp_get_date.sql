-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_get_date


CREATE PROCEDURE dbo.usp_get_date	
AS
BEGIN
	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    SELECT GETDATE();
	
END

