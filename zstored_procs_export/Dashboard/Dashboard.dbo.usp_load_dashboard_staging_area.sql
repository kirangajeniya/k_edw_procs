-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_load_dashboard_staging_area


CREATE PROCEDURE dbo.usp_load_dashboard_staging_area
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_load_dashboard_staging_area
	**		Desc:	
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  ?           ?                  Initial creation.
  **	  27/09/2016  Robert Mc Gonigle  Moved setting of  creation.
  **                                   Moved 'Allow_Dashboard_Refresh' flag update to this proc
  **                                   from AW_EDW.legacy.usp_load_earnings_darwin.
	**                                   AccuRev 3670. SD-4875, CCB #8821.
	******************************************************************************/
	
    BEGIN

        TRUNCATE TABLE stage.brokers
        -- TRUNCATE TABLE stage.earnings -- dropped at start of load proc
        TRUNCATE TABLE stage.map_policies
        TRUNCATE TABLE stage.naics
        TRUNCATE TABLE stage.policies
        TRUNCATE TABLE stage.section_details

        --EXEC Dashboard.stage.usp_load_section_details        

        EXEC Dashboard.stage.usp_load_map_policies

        EXEC Dashboard.stage.usp_load_policies

        EXEC Dashboard.stage.usp_load_brokers

        EXEC Dashboard.stage.usp_load_naics

        EXEC Dashboard.stage.usp_load_earnings        

        EXEC Dashboard.stage.usp_load_limits   

	      UPDATE EDW_Staging.dbo._ETLControl 
        SET etlData = 1 , LastUpdated = GETDATE()
        WHERE etlKey = 'Allow_Dashboard_Refresh'
        
    END
