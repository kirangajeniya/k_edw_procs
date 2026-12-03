-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Set_Buildtype



CREATE PROCEDURE [dbo].[usp_Dashboard_Set_Buildtype] (@BuildType VARCHAR(10) = NULL)
AS  

	/**********************************************************************************************************
	**     Name:      usp_Dashboard_Set_Buildtype
	**     Desc:      Set the current Dashboard build type
	**     Table(s):  admin.BuildParameters
	**
	**     Date:         Author:         Description:
	**     ----------    ------------    -------------------------------------
	**     03/24/2016    Brent Dej       Initial Version
    **********************************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    BEGIN TRY 
        BEGIN TRANSACTION 

        IF UPPER(@BuildType) IN ('FULL','GL/PLAN','PLAN ONLY') 
		BEGIN
			UPDATE admin.BuildParameters
			SET ParameterValue = UPPER(@BuildType), CreationDate = GETDATE()
			WHERE ParameterName = 'BuildType'
		END

        COMMIT TRANSACTION 
    END TRY

    BEGIN CATCH
       IF @@TRANCOUNT > 0 
          BEGIN
             ROLLBACK TRANSACTION ;
          END
    END CATCH

