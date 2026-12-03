-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_RS_DIRECT_ALL_UPDATE_HISTORY_updated_columns



CREATE PROCEDURE dbo.usp_update_RS_DIRECT_ALL_UPDATE_HISTORY_updated_columns
AS
BEGIN
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 

	EXEC dbo.usp_update_RS_DIRECT_ACCOUNT_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_ACCOUNT_IN_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_ACCOUNT_OUT_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_CLAIM_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_CLAIM_IN_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_CLAIM_OUT_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_UNDERWRITING_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_UNDERWRITING_IN_UPDATE_HISTORY_updated_columns
	EXEC dbo.usp_update_RS_DIRECT_UNDERWRITING_OUT_UPDATE_HISTORY_updated_columns
	
END