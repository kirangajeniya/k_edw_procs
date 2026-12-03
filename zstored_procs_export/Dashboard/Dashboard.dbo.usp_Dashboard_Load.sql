-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load


CREATE PROCEDURE dbo.usp_Dashboard_Load (@runType CHAR(2) = NULL)
AS 

	/*****************************************************************************************************
	**		Name:	dbo.usp_Dashboard_Load
	**     		Desc:      Primary procedure to load & populate the Dashboard Datamart
	**     		Parameter: @runType, allowable values:
	**                    DV - daily build, verbose mode (detailed logging)
	**                    DN - daily build, non-verbose mode
	**                    MV - month-end (complete) build, verbose mode
	**                    MN - month-end build, non-verbose mode
	**                    Default (no parm passed) - daily non-verbose mode
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     09/24/2009    Jeff Devine          Initial Version
	**     03/20/2010    Jeff Devine	  Updated order for new expense process
	**     07/20/2010    Brent Dej            Call new sp to populate expense allocations
	**     10/15/2010    Brent Dej            Call sp for Submission, Limit & Retention
	**     11/10/2010    Brent Dej            Changes for daily Dashboard build
	**     04/25/2011    Brent Dej            Professional lines split
        **     08/22/2011    Brent Dej            Call sp for Accident Year (Programs) data load
        **     08/23/2011    Brent Dej            Drop parm on claims sp call
        **     09/21/2011    Brent Dej            Special Claims only release (No AY, Lim or Ret)
        **     09/27/2011    Brent Dej            Re-incorporate AY, Lim & Ret
	**     11/26/12      rmm                  fully qualified names
        **     08/19/2013    Brent Dej            Incorporate new business types for AWW
        **     09/06/2013    Brent Dej            Fix inconsistent assured/ceding countries
        **     09/06/2013    Brent Dej            Add DROP PROC stmt
        **     11/19/2014    Brent Dej            Bermuda segment reorg
        **     07/08/2015    Brent Dej            Allow for partial Dashboard builds
        **     12/29/2015    Brent Dej            Remove PL split (handled in SUN6)
        **     12/05/2016    Brent Dej            Update current Dashboard period from Buid_Date (_ETLControl)
        **     07/27/2017    Brent Dej            Add flag to signal database load in progress (used by Admin App)
        **     01/19/2020    Brent Dej            Disable logging of mapping issues 
        **     02/16/2021    Brent Dej            Disable sub-LOB map auto-creation
        **     07/22/2021    Brent Dej            Disable Claims load (tabs have been disabled in the dashboard UI)
        **     07/23/2021    Brent Dej            Include new REDO build type
        **     07/27/2021    Brent Dej            Re-enable Claims as per Finance
	*****************************************************************************************************/

    SET NOCOUNT ON

    -- required for OPENQUERY
    SET ANSI_WARNINGS ON
    SET ANSI_NULLS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP


    /*
     * Step 0 - Parameter parsing (doing a bit of logic to support call w/o parm)
     */

    DECLARE @verbose CHAR(1)
    DECLARE @frequency CHAR(1)
        
    IF @runType IS NOT NULL AND LEN(@runType) != 2 
        BEGIN
           RAISERROR ('Invalid parameter (length) passed to procedure usp_Dashboard_Load', 16, 1)
           RETURN
        END

    IF @runType IS NOT NULL AND @runType NOT IN ('DV','DN', 'MV','MN')
        BEGIN
           RAISERROR ('Invalid parameter (value) passed to procedure usp_Dashboard_Load', 16, 1)
           RETURN
    END

    SELECT @frequency = SUBSTRING(IsNull(@runType,'DN'),1,1)

    -- force the (non-)verbose parm to NULL to support existing calling syntax of sub-procs  
    SELECT @verbose = NULL
    IF @runType IS NOT NULL and SUBSTRING(@runType,2,1) = 'V'
     	BEGIN 
           SELECT @verbose = SUBSTRING(@runType,2,1)
        END


    BEGIN TRY 
	
        -- flag Dashboard load in progress
        UPDATE EDW_Staging.dbo._ETLControl 
           SET etlData = 0
           WHERE etlKey = 'Allow_Dashboard_QV_Reload'

	/*
	 * Step 1 - Load missing LOB mappings - Cancelled, No Longer Used
	 */
       

	/*
	 * Step 2 - Load GL Data
	 */
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','PLAN ONLY','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_GL_Stage @Verbose
        END

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','PLAN ONLY','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Perf_Forecast_Stage @Verbose -- append forecast performance data
        END

	/*
	 * Step 3 - Load Expense Details, must come here so GL Measures can grab allocated expenses
	 */ 

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Expenses_Stage @Verbose
        END

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','PLAN ONLY','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Expense_Forecast_Stage @Verbose  --append forecast expense data
	END
	
	/*
	 * Step 4 - Show test results if we are in Verbose mode
	 */ 

        IF @frequency = 'M' AND @Verbose IS NOT NULL
           BEGIN
              exec dashboard.dbo.usp_Dashboard_Test_GL_Stage
           END
	

	/*
	 * Step 5 - Process calculated measures and load everything to dbo.StagePerformance
	 */ 
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','PLAN ONLY','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_GL_Measures @Verbose
        END
	
	/*
	 * Step 6 - Show test results if we are in Verbose mode
	 */ 

        IF @frequency = 'M' AND @Verbose IS NOT NULL
           BEGIN
              exec dashboard.dbo.usp_Dashboard_Test_Performance_Stage
           END
	
	
	/*
	 * Step 7 - Load Policy Data 
	 */ 

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Policy_Stage @Verbose	
        END
		
	
	/*
	 * Step 8 - Test the final product
	 */ 
        IF @frequency = 'M' AND @Verbose IS NOT NULL
           BEGIN
              exec dashboard.dbo.usp_Dashboard_Test_Policy_Stage
           END
	
	/*
	 * Step 9 - Load Expense Allocations
	 */ 
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','GL/PLAN','PLAN ONLY','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Expense_Allocations_Stage @Verbose
	END

	
	/*
	 * Step 10 - Load Submission page data
	 */

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN 
           exec dashboard.dbo.usp_Dashboard_Load_Submission_Stage @Verbose
	END

	
	/*
	 * Step 11 - Load Limit page data
	 */ 

        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Limit_Stage @Verbose  
        END

	/*
	 * Step 12 - Load Claim details (Disabled Jul 22, 2021 -  clear old data, if any)
	 */ 
        
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
            exec dashboard.dbo.usp_Dashboard_Load_Claim_Stage 
	END


	/*
	 * Step 13 - Load Retention page data
	 */ 
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
           exec dashboard.dbo.usp_Dashboard_Load_Retention_Stage @Verbose 
        END

	/*
	 * Step 14 - Accident Year page data
	 */ 
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
	    exec dashboard.dbo.usp_Dashboard_Load_AccidentYear_Stage  
        END

	/*
	 * Step 15 - Look for any mapping exceptions - ** Cancelled - no longer generated daily **
	 */ 
       

           -- collapse duplicate dimension IDs

           SELECT a.DimensionID as OldDimensionID, b.NewDimensionID
              INTO #tmpFixDims
           FROM dbo.StageDimension a
           INNER JOIN 
               (SELECT Period, Segment, Region, Office, BusinessType, LineOfBusiness, MIN(DimensionID) as NewDimensionID
                FROM dbo.StageDimension
                GROUP BY Period, Segment, Region, Office, BusinessType, LineOfBusiness HAVING COUNT(*) > 1) b
           ON a.Period = b.Period
           AND a.Segment = b.Segment
           AND a.Region = b.Region
           AND a.Office = b.Office
           AND a.BusinessType = b.BusinessType
           AND a.LineOfBusiness = b.LineOfBusiness
           WHERE a.DimensionID <> b.NewDimensionID

           UPDATE Dashboard.dbo.StagePolicy
              SET DimensionID = b.NewDimensionID
           FROM dbo.StagePolicy a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageClaim
              SET DimensionID = b.NewDimensionID
           FROM dbo.StageClaim a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageAccidentYearRpt
              SET DimensionID = b.NewDimensionID
           FROM dbo.StageAccidentYearRpt a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageExpenses
              SET DimensionID = b.NewDimensionID
           FROM dbo.StageExpenses a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageLimit
              SET DimensionID = b.NewDimensionID
           FROM dbo.StageLimit a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StagePerformance
              SET DimensionID = b.NewDimensionID
           FROM dbo.StagePerformance a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageRetention
              SET DimensionID = b.NewDimensionID
           FROM dbo.Stageretention a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID

           UPDATE Dashboard.dbo.StageSubmission
              SET DimensionID = b.NewDimensionID
           FROM dbo.StageSubmission a
           INNER JOIN #tmpFixDims b ON a.DimensionID = b.OldDimensionID
 
           DELETE FROM Dashboard.dbo.StageDimension
           WHERE DimensionID IN (SELECT OldDimensionID FROM #tmpFixDims)


	/*
         * Step 17 - apply (assured/ceding) country name consistency mapping
         */
        IF EXISTS (SELECT 1 FROM [Dashboard].[admin].[BuildParameters] WHERE ParameterName = 'BuildType' AND ParameterValue IN ('FULL','REDO'))
        BEGIN
           UPDATE dbo.StagePolicy
              SET AssuredCountry = c.MappedCountry
           FROM dbo.StagePolicy p
              INNER JOIN map.CountryName c
              ON p.AssuredCountry = c.SourceCountry
        END

	/*
         * Step 18 - Update the current period indicators - used for Rolling13 charts, etc
         */
       UPDATE dashboard.admin.BuildParameters
          SET ParameterValue = (SELECT CONVERT(varchar(4),YEAR(etlData)) + RIGHT('00'
		 + CONVERT(varchar,MONTH(etlData)),3) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'Build_Date'),
           CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'CurrentPeriod'

       UPDATE dashboard.admin.BuildParameters
          SET ParameterValue = GETDATE(), CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'DashboardRefresh'


       UPDATE dashboard.admin.BuildParameters
          SET ParameterValue = (SELECT MAX(TimeStamp) FROM dbo.StageForecastPerformance), CreationDate = GETDATE()
       -- limit update to given parameter
       WHERE ParameterName = 'ForecastRefresh'


		
	/*Gather info for etl_controller*/

        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
		SELECT @v_data_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
	
        -- flag Dashboard load finished
        UPDATE EDW_Staging.dbo._ETLControl 
           SET etlData = 1
           WHERE etlKey = 'Allow_Dashboard_QV_Reload'					

    END TRY

    BEGIN CATCH
        
        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


