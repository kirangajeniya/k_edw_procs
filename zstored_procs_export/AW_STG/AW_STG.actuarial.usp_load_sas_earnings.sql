-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_earnings


CREATE PROCEDURE [actuarial].[usp_load_sas_earnings]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_sas_earnings
	*		Desc:	Loads policy fact tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.SAS_Policy
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
	*		08/02/2011	Jeff Devine		     Initial version
	*		08/05/2011	Jeff Devine		     Updated to new template
  *   09/02/2014	Robert Mc Gonigle  Moving Actuarial SAS procs to AW_STG.
  *                                  Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
  			29-Jul-2015			tq				removed filter on program business
  **    15/04/2019	Robert Mc Gonigle  Exclude Websure records that have the old format numbers.
  **                                   Jira WEB-176.  
  **    03/06/2020  Jerry Fernandez    Add Amount Columns in Original Currency(EDW-4042)
  **    17/07/2020  Jerry Fernandez    Added a field for Original Currency
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			-- Truncate table
			TRUNCATE TABLE actuarial.SAS_Earnings
 
			-- Load table
			INSERT INTO actuarial.SAS_Earnings
			(PlcyNbr
				,ProdDeptNm
				,LOB
				,QuoteNbr
				,CededPlcyNbr
				,AcctPeriodDate
				,AcctPeriod
				,OriginalCurrency
				,EarnedPremiumUSD
				,EarnedPremiumORIG
				,EarnedCededPremiumUSD
				,EarnedCededPremiumORIG
				,PremiumUSD
				,PremiumORIG
				,CededPremiumUSD
				,CededPremiumORIG
				,EarnedAcqCostUSD
				,EarnedAcqCostORIG
				,EarnedCededAcqCostUSD
				,EarnedCededAcqCostORIG
				)
			SELECT 
				TBL_EP_GP.[Policy Number] AS PlcyNbr, 
				TBL_EP_GP.[Product Department Name] AS ProdDeptNm, 
				TBL_EP_GP.[LOB_NAME] AS LOB,
				CAST(null AS varchar(200)) AS QuoteNbr,
				TBL_EP_GP.[CededPolicyNumber] AS CededPlcyNbr, 
				TBL_EP_GP.[Accounting Period Date] AS AcctPeriodDate, 
				TBL_EP_GP.AdjAccountPeriod AS AcctPeriod, 
				TBL_EP_GP.OriginalCurrencyCode as OriginalCurrency,
				SUM(TBL_EP_GP.[Earned Premium (USD)]) AS EarnedPremiumUSD, 
				SUM(TBL_EP_GP.[Earned Premium (Original)]) AS EarnedPremiumORIG, 
				SUM(TBL_EP_GP.[Earned Ceded Premium (USD)]) AS EarnedCededPremiumUSD, 
				SUM(TBL_EP_GP.[Earned Ceded Premium (Original)]) AS EarnedCededPremiumORIG, 
				SUM(TBL_EP_GP.[Premium (USD)]) AS PremiumUSD, 
				SUM(TBL_EP_GP.[Premium (Original)]) AS PremiumORIG, 
				SUM(TBL_EP_GP.[Ceded Premium (USD)]) AS CededPremiumUSD, 
				SUM(TBL_EP_GP.[Ceded Premium (Original)]) AS CededPremiumORIG, 
				SUM(TBL_EP_GP.[Earned Acquisition Cost (USD)]) AS EarnedAcqCostUSD, 
				SUM(TBL_EP_GP.[Earned Acquisition Cost (Original)]) AS EarnedAcqCostORIG, 
				SUM(TBL_EP_GP.[Earned Ceded Acquisition Cost (USD)]) AS EarnedCededAcqCostUSD,
				SUM(TBL_EP_GP.[Earned Ceded Acquisition Cost (Original)]) AS EarnedCededAcqCostORIG
			FROM 
				EARNINGS.dbo.TBL_EP_GP TBL_EP_GP
			WHERE 
				TBL_EP_GP.[Product Department Name] NOT IN ('ibind')
			GROUP BY 
				TBL_EP_GP.[Policy Number], 
				TBL_EP_GP.[Product Department Name], 
				TBL_EP_GP.[LOB_NAME], 
				TBL_EP_GP.[CededPolicyNumber],
				TBL_EP_GP.[Accounting Period Date], 
				TBL_EP_GP.AdjAccountPeriod,
				TBL_EP_GP.OriginalCurrencyCode

        --remove Websure records with the old style policy numbers
        DELETE ear
        FROM aw_stg.actuarial.SAS_Earnings ear
        JOIN EDW_PREPROD.cognos.att_plcy pol
        ON ear.PlcyNbr = pol.plcy_cd
        WHERE pol.source_key = 11  -- websure
        AND pol.end_date = '9999-12-31 00:00:00.000'
        AND ear.PlcyNbr NOT LIKE '%/%'

			-- Update Quote Number
			UPDATE 
				actuarial.SAS_Earnings
			SET	
				QuoteNbr = pol.QuoteNbr 
			FROM 
				actuarial.SAS_Earnings pr
			INNER JOIN
				actuarial.SAS_Policy pol
					ON pol.PlcyNbr = pr.PlcyNbr 
						COLLATE database_default;
 					
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table actuarial.SAS_Earnings for SAS Reporting'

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
            @status = 0, @remedy = 'Contact Tom Quinn and Guido Govers'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

