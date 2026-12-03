-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_Genius


CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Tables_Build_Genius]
AS /*****************************************************************************
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/24/2009	rmotiani		Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_Tables_Build.sql
	**		11/02/2010	rmotiani		removed all lloyds lookup tables and put them in seperate stored procs
	**		12/12/2012	rmm				proc template & tuning - was running 14 mins
	**		12/28/2012	rmm				changed tables to views for the simple source queries
	**		1/30/13		rmm				changed drops to truncates
	**		3/3/13		tap				remove join to MAP_CLM in Recoverables Base - Losses for performance
	**		4/16/13		tq				added trade credit lookup
	**		4/17/13		tq				revised trade credit lookup to add obligor limit
	**		4/26/13		tq				Added Lookup Product Table
	**		6/20/13		tq				fixed project, lob and cob values in TradeCredit lookup
	**		7/22/13		tq				New Trade Credit columns added
	**		7/24/13		tq				Minor revision to Trade Credit logic for CountryOfSection
	**		9/13/13		tq				Changed Obligor limit on Trade Credit Lookup to use function
	**		9/30/13		tq				Added Section and Section Detail to Trade Credit Lookup
	**		10/14/13	tq				Default Obligor limit currency to be limit currency when blank
	**		10/14/13	tq				Added Obligor NAIC and Type
	**		10/17/13	tq				Fix Obligor and Guarantor Limits
	**		10/18/13	tq				Convert Obligor Limit to decimal
	**		12/19/13	tq				Fix Obligor Limit update and add USD columns
	**		12/20/13	tq				Fix join for Guarantor
	**		04/28/14	tq				Add Issuance and UWFlags tables
	**		05/15/14	tq				Add Payment ledger Lookup
	**		06/17/14	tq				Add Ventilated Policies Lookup
	**		06/27/14	tq				Added $ handling for ObligorLimit/GuuarantorLimit on lookup_tradecredit
	**		07/30/14	tq				Date issues on DateFinalRevisedPolicySenttoBroker
	**		08/13/14	tq				Maint Ded lookup
	**		09/26/14	tq				Obligor Limit overstated
	**		10/08/14	tq				NZ MGA Table
	**		11/17/14	tq				Fix Issuance PK issue with SDCode
	**		11/18/14	tq				Obligor Limit overstated round 2
	**		11/24/14	tq				Obligor Limit overstated round 3
	**		11/24/14	tq				Trade Credit fix country of section - inner to left outer join
	**		12/17/14	tq				Genius Payment Ledger Table Revisions
	**		01/14/15	tq				Genius Payment Ledger Table Add Broker
	**		01/14/15	tq				Genius Industry Class - populate
	**		01/29/15	tq				Genius Payment Ledger Table Fix Broker Join
	**		02/19/15	tq				Fix for EL Excluded to use SD 001
	**		02/20/15	tq				Add Account Master and Code to Genius Payment Ledger
	**		02/23/15	tq				LOOKUP_POLICY_ISSUANCE > Changes to DateFinalRevisedPolicySenttoBroker to use Genius date format
	**		02/24/15	tq				LOOKUP_POLICY_ISSUANCE > Add CASP, PROP and CASH. CASP and PROP use OCC (like CASG), CASH uses DATA
	**		05/11/15	tq				New payee involvements 
	**		05/21/15	tq				Payment Ledger - add column for Further Credit
	**		07/24/15	tq				Update DateFinalRevisedPolicySenttoBroker to work for Prop / Add name type for name involvements
	**		08/25/15	tq				Change Vetted_On to be date conversion in LOOKUP_GNS_PAYMENT_LEDGER
	**		08/26/15	tq				Addition of PayeeCode to LOOKUP_GNS_PAYMENT_LEDGER
	**		08/27/15	RMG				SET ANSI_WARNINGS OFF on INSERT queries with GROUP BYs to avoid null/aggregate warnings
	**                        being seen as errors by SSIS.
	**                        AccuRev 1620, INC0226865, CCB #5487.
	**		09/10/15	tq				Lookup PML
	**		09/30/15	tq				LOOKUP_LLOYDS_TYPEOFSUBCLASS
	**		10/01/15	RMG				Added fix from production to allow for 'None' in int field
	**                        NbrTimesPolicyHasBeenReturnedbyBroker (01 Cash update).
	**                        Tacking on to AR#1711.
	**                        AccuRev 1711, INC0236736, CCB #5675.
	**		10/07/15	tq    Genius Payment Ledger Authorized on 
	**		10/16/15	pc		added load for EDW_PREPROD.dbo.LOOKUP_GENIUS_INVOICE_DETAILS
	**		10/22/15	tq		Fix Granularity of LOOKUP_GENIUS_INDUSTRY_CLASS to be at Section Detail Level AR1746
	**		11/10/15	tq		Genius Payment Ledger Table Add AuditNumber 
	**		11/19/15	tq		LOOKUP_GENIUS_BANK_TRANSACTIONS
	**		11/20/15	pc		EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE
	**		01/05/16	tq		EDW_PREPROD.dbo.LOOKUP_CEAR
  **    09/15/16  RMG   Added JournalStatus to EDW_PREPROD.dbo.LOOKUP_GENIUS_BANK_TRANSACTIONS.
  **                    AccuRev 2780. INC0311793, CCB #7485.
  **		24/03/16	KB		Add Payee legal Name to Genius Payment ledger INC0276634 CCB 6640 AR 2077
	**		28Sep2017	CG		Included Genius AGEDIN and AGEDOUT Monthly load processes
	**		01/30/18	tp		Move LOOKUP_GNS_PAYMENT_LEDGER table upate to genius cleanup proc
    **		02/16/18	RMG		Aggregated load of EDW_PREPROD.dbo.LOOKUP_GENIUS_INVOICE_DETAILS as we were getting multiple statements.
	**		26/09/18	SN		Adjusted the MAP_AAO_BROKER_TYPE loads to skip the edw2 data(premium,fgen,et)
	**		03/06/19	tp		Create individual procs for each lookup and execute each from thos master proc
		 2020-06-29	    GE		Update the Lookup GNS Aged IN/OUT to not use sandbox tables and call single proc
        **      2021-08-05      BJD             Remove usp_load_LOOKUP_GENIUS_RECOVERABLES - no longer used
        **      2022-04-14      TAP             Add LOOKUP_GENIUS_COVERAGE_DESCRIPTION 
		**      2023-12-22      SnGaikwad  		Added EDW_PREPROD.reporting.usp_report_FXGainLossReport

	*******************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

		-- EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_RECOVERABLES; -- Disabled Aug 05, 2021
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_TRADE_CREDIT;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_VENTILATED_POLICIES;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_PAYEEINVOLVEMENTS;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_INVOICE_DETAILS;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_BANK_TRANSACTIONS;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_MAP_AAO_BROKER_TYPE;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_COVERAGE_DESCRIPTION;
		EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GNS_AGEDIN_AGEDOUT_INSERT;
		EXEC EDW_PREPROD.reporting.usp_report_FXGainLossReport;

		BEGIN TRY 

        BEGIN TRANSACTION; 
	
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    
		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY
    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';
		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';
		/*Raise error to SQL Agent*/
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

