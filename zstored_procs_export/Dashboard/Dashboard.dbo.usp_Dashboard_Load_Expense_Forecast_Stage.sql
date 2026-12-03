-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Expense_Forecast_Stage


CREATE PROCEDURE [dbo].[usp_Dashboard_Load_Expense_Forecast_Stage] (@Verbose CHAR = NULL)
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_Dashboard_Load_Expense_Forecast_Stage
	**     Desc:    Loads forecast detailed expense data exported from Cognos Analyst
	**     Tables:  
	** 		dbo.StageDirectExpense
	** 		dbo.StageExpense
	**              dbo.StageDimension
	**     Note:    Called immediately following the StageExpense load which clears the expense table
	**
	**		Date:	      Author:	     Description:
	**		----------    -----------    ---------------------------------------
	**              11/30/2010    Brent Dej      Initial Version
	**              03/14/2011    Jeff Devine    Added in owner (dbo) on create
	**              06/24/2011    Brent Dej      Fix bug in HoldCo allocations
	**		3/1/13	      rmm            proc template
	**              02/16/2016    Brent Dej      SUN6 Implementation
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		



   /*
    * 
    * Step 2 - Clear out any existing forecast data (allows us to re-load revised forecast data mid-period)
    *
    */
   DELETE dashboard.dbo.StageExpenses 
      FROM dashboard.dbo.StageExpenses exp
           INNER JOIN dashboard.dbo.stagedimension dim ON exp.DimensionID = dim.DimensionID
      WHERE dim.Period > (SELECT ParameterValue       FROM dashboard.admin.BuildParameters      WHERE ParameterName = 'GLActualsStop') AND exp.IsActual = 1 



  
   /*
    * 
    * Step 3 - Load all forecast NON-HOLDING COMPANY dimensions into StageDimension
    *
    */

   INSERT INTO dashboard.dbo.stagedimension
   SELECT DISTINCT
      ex.Period,
      CONVERT(varchar,RIGHT(ex.Period,2)) + '/01/' + CONVERT(varchar,LEFT(ex.Period,4)) as Date,
      ISNULL(seg.Segment,'Not Coded') as Segment,
      ISNULL(brn.Region, 'Not Coded') as Region,
      ISNULL(brn.Branch, 'Not Coded') as Office,
      ISNULL(seg.BusinessType, 'Not Coded') as BusinessType,
      ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded')  as LineOfBusiness
   FROM dashboard.dbo.StageDirectExpenses ex
      INNER JOIN dashboard.map.AnalystLineOfBusiness a
         ON ex.LineOfBusiness = a.AnalystLineOfBusiness
        INNER JOIN map.SunLineOfBusiness lob
            ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
         INNER JOIN map.SunSegmentBusType  seg
            ON a.GLSegment = seg.GLSegment 
         INNER JOIN map.SunBranch brn
            ON a.GLBranch = brn.GLBranch 
         LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
            ON a.GLSegment = lo.Segment
            AND a.SunLineOfBusiness = lo.LineOfBusiness
         LEFT OUTER JOIN dbo.StageDimension d
            ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
            AND ISNULL(brn.Region, 'Not Coded') = d.Region 
            AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
            AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
            AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
            AND ex.Period = d.Period
   WHERE  ex.Amount != 0 
      AND ex.IsForecast = 1
      AND ex.LineOfBusiness != 'AWAH Corporate'
      AND ex.Period > (SELECT ParameterValue       FROM dashboard.admin.BuildParameters      WHERE ParameterName = 'GLActualsStop')	
      AND ex.Active = 1
      AND d.DimensionID IS NULL


   /*
    * 
    * Step 4 - Load all forecast HOLDING COMPANY dimensions into StageDimension
    *
    */
   INSERT INTO dashboard.dbo.stagedimension
   SELECT DISTINCT
      ex.Period,
      CONVERT(varchar,RIGHT(ex.Period,2)) + '/01/' + CONVERT(varchar,LEFT(ex.Period,4)) as Date,
      alloc.Segment,
      'Not Coded',
      'Not Coded',
      'Not Coded',
      'Holding Company' as LineOfBusiness
   FROM dashboard.dbo.StageDirectExpenses ex
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON alloc.IsForecast = 1
         AND ex.Period between alloc.PeriodStart and alloc.PeriodEnd
      LEFT OUTER JOIN dashboard.dbo.stagedimension d
         ON alloc.Segment = d.Segment 
         AND 'Not Coded' = d.Region 
         AND 'Not Coded' = d.Office 
         AND 'Not Coded' = d.BusinessType 
         AND 'Holding Company' = d.LineOfBusiness 
         AND ex.Period = d.Period
    WHERE  ex.Amount != 0 
       AND ex.IsForecast = 1
       AND ex.LineOfBusiness = 'AWAH Corporate'
       AND ex.Period > (SELECT ParameterValue       FROM dashboard.admin.BuildParameters      WHERE ParameterName = 'GLActualsStop')	
       AND ex.Active = 1
       AND d.DimensionID IS NULL


   /*
    * 
    * Step 5 - Load all forecast NON-HOLDING COMPANY direct expenses into StageExpenses
    *
    */
   INSERT dashboard.dbo.StageExpenses
   SELECT d.DimensionID,
      e.ExpenseCategory,
      'XLS Load',
      SUBSTRING(ex.CycleMonth,1,10),
      e.Name,
      (ex.Amount * -1.00),  -- Jan 17, 2011
      e.NumberFormat,
      e.Multiplier,
      ex.IsForecast,
      ex.IsBudget,   -- always 0 for forecast
      e.Negate,
      e.SortOrder,
      e.BoldReportLine
   FROM dashboard.dbo.StageDirectExpenses ex
      INNER JOIN dashboard.map.AnalystLineOfBusiness a
         ON ex.LineOfBusiness = a.AnalystLineOfBusiness
      INNER JOIN map.SunLineOfBusiness lob
         ON a.SunLineOfBusiness = lob.SunLineOfBusiness 
      INNER JOIN map.SunSegmentBusType  seg
         ON a.GLSegment = seg.GLSegment 
      INNER JOIN map.SunBranch brn
         ON a.GLBranch = brn.GLBranch 
      LEFT OUTER JOIN Dashboard.map.LineOfBusinessOverride lo
         ON a.GLSegment = lo.Segment
         AND a.SunLineOfBusiness = lo.LineOfBusiness
      INNER JOIN dbo.StageDimension d
         ON ISNULL(seg.Segment,'Not Coded') = d.Segment 
         AND ISNULL(brn.Region, 'Not Coded') = d.Region 
         AND ISNULL(brn.Branch, 'Not Coded') = d.Office 
         AND ISNULL(seg.BusinessType, 'Not Coded') = d.BusinessType 
         AND ISNULL(COALESCE(lo.LOBOverride, lob.LineOfBusiness),'Not Coded') = d.LineOfBusiness 
         AND ex.Period = d.Period
      INNER JOIN 
         (SELECT DISTINCT ExpenseCategory, Name, 
             Negate, SortOrder, NumberFormat, Multiplier, BoldReportLine
          FROM [Dashboard].[admin].[DataImportExpenseCodes]
          WHERE ExpenseType = 'Direct') e
          ON ex.NAme = e.Name
   WHERE  ex.Amount != 0 
      AND ex.IsForecast = 1
      AND ex.LineOfBusiness != 'AWAH Corporate'
      AND ex.Period > (SELECT ParameterValue       FROM dashboard.admin.BuildParameters      WHERE ParameterName = 'GLActualsStop')	
      AND ex.Active = 1


   /*
    * 
    * Step 6 - Load all forecast HOLDING COMPANY direct expenses into StageExpenses
    *
    */


   INSERT dashboard.dbo.StageExpenses
   SELECT  d.DimensionID,
      e.ExpenseCategory,
      'XLS Load',
      SUBSTRING(ex.CycleMonth,1,10),
      e.Name,
      (ex.Amount * alloc.Allocation * -1.00),  -- Jun 24, 2011: was missing the alloc %
      e.NumberFormat,
      e.Multiplier,
      ex.IsForecast,
      ex.IsBudget,   -- always 0 for forecast
      e.Negate,
      e.SortOrder,
      e.BoldReportLine
   FROM dashboard.dbo.StageDirectExpenses ex
      INNER JOIN admin.HoldingCompanyExpenseAllocations alloc
         ON alloc.IsForecast = 1
         AND ex.Period between alloc.PeriodStart and alloc.PeriodEnd
      INNER JOIN dashboard.dbo.stagedimension d
         ON alloc.Segment = d.Segment 
         AND 'Not Coded' = d.Region 
         AND 'Not Coded' = d.Office 
         AND 'Not Coded' = d.BusinessType 
         AND 'Holding Company' = d.LineOfBusiness 
         AND ex.Period = d.Period
      INNER JOIN 
         (SELECT DISTINCT ExpenseCategory, Name, 
             Negate, SortOrder, NumberFormat, Multiplier, BoldReportLine
          FROM [Dashboard].[admin].[DataImportExpenseCodes]
          WHERE ExpenseType = 'Direct') e
          ON ex.Name = e.Name
   WHERE  ex.Amount != 0 
      AND ex.IsForecast = 1
      AND ex.LineOfBusiness = 'AWAH Corporate'
      AND ex.Period > (SELECT ParameterValue       FROM dashboard.admin.BuildParameters      WHERE ParameterName = 'GLActualsStop')	
      AND ex.Active = 1



	
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


