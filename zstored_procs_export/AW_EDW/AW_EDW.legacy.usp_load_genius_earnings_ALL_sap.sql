-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_genius_earnings_ALL_sap


CREATE   PROCEDURE [legacy].[usp_load_genius_earnings_ALL_sap]
AS 
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        
        EXEC [legacy].[usp_STG_EarnedPremium_Genius_Ceded_sap];
        EXEC [legacy].[usp_STG_EarnedPremium_Genius_Gross_sap];
        EXEC [legacy].[usp_load_genius_gross_premiums_sap];    
		        
		EXEC [legacy].[usp_load_genius_premiums_sap];
		EXEC [legacy].[usp_load_genius_earnings_sap];

    END TRY
    BEGIN CATCH
        PRINT ERROR_MESSAGE();
    END CATCH
END;
