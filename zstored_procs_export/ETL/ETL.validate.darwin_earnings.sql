-- Database: ETL
-- Schema: validate
-- Procedure: darwin_earnings


CREATE PROCEDURE [validate].[darwin_earnings]
AS /*
 *	Name:			validate.darwin_earnings
 *	Author:			Neil Reilly
 *	Date:			2011-07-20
 *	Description:	
 *	Revision:		YYYY-MM-DD Author - What revision was...
 *
 */

    SET NOCOUNT ON
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_max_valid_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_max_valid_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = 'validate.darwin_earnings'
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED 

        SELECT  SUM(earned_premium_at_source) AS earned_premium ,
                SUM(earned_commission_at_source) AS earned_commission ,
                -1 * SUM(ceded_earned_premium_at_source) AS ceded_earned_premium ,
                SUM(ceded_earned_commission_at_source) AS ceded_earned_commission ,
                'source' AS source
        INTO    #results
        FROM    ( SELECT    ISNULL(earned_premium_at_source, 0.00) AS earned_premium_at_source ,
                            -1 * ISNULL(earned_commission_at_source, 0.00) AS earned_commission_at_source ,
                            ISNULL(ceded_earned_premium_at_source, 0.00) AS ceded_earned_premium_at_source ,
                            ISNULL(ceded_earned_commission_at_source, 0.00) AS ceded_earned_commission_at_source
                  FROM      ( SELECT    SUM(CAST(PREMIUMEARNED AS MONEY)) AS earned_premium_at_source ,
                                        SUM(CAST(COMMISSIONEARNED AS MONEY)) AS earned_commission_at_source ,
                                        NULL AS ceded_earned_premium_at_source ,
                                        NULL AS ceded_earned_commission_at_source
                              FROM      SRC_DRW_DB.dbo.V_EDW_GROSS_EARNINGS_FULL
                              UNION ALL
                              SELECT    NULL AS earned_premium_at_source ,
                                        NULL AS earned_commission_at_source ,
                                        SUM(CAST(CEDEDPREMIUMEARNED AS MONEY)) AS ceded_earned_premium_at_source ,
                                        SUM(CAST(CEDEDCOMMISSIONEARNED AS MONEY)) AS ceded_earned_commission_at_source
                              FROM      SRC_DRW_DB.dbo.V_EDW_CEDED_EARNINGS_FULL
                            ) AS s1
                ) AS s2
        UNION ALL
        SELECT  SUM(EarnedPremUSD) AS earned_premium ,
                SUM(EarnedAcquisitionCostUSD) AS earned_acquisition_cost ,
                SUM(EarnedCededPremUSD) AS ceded_earned_premium ,
                SUM(EarnedCededAcquisitionCostUSD) AS ceded_earned_acquisition_cost ,
                'tmp_EP_DRW' AS source
        FROM    EARNINGS.dbo.tmp_EP_DRW
        UNION ALL
        SELECT  SUM([Earned Premium (USD)]) AS earned_premium ,
                SUM([Earned Acquisition Cost (USD)]) AS earned_acquisition_cost ,
                SUM([Earned Ceded Premium (USD)]) AS ceded_earned_premium ,
                SUM([Earned Ceded Acquisition Cost (USD)]) AS ceded_earned_acquisition_cost ,
                'darwin_premiums' AS source
        FROM    aw_edw.legacy.darwin_premiums
        UNION ALL
        SELECT  SUM([Earned Premium (USD)]) AS earned_premium ,
                SUM([Earned Acquisition Cost (USD)]) earned_acquisition_cost ,
                SUM([Earned Ceded Premium (USD)]) AS ceded_earned_premium ,
                SUM([Earned Ceded Acquisition Cost (USD)]) AS ceded_earned_acquisition_cost ,
                'darwin_earnings' AS source
        FROM    aw_edw.legacy.darwin_earnings 

        IF EXISTS ( SELECT  earned_premium ,
                            earned_commission ,
                            ceded_earned_premium ,
                            ceded_earned_commission ,
                            COUNT(*)
                    FROM    #results
                    GROUP BY earned_premium ,
                            earned_commission ,
                            ceded_earned_premium ,
                            ceded_earned_commission
                    HAVING  COUNT(*) != 4 ) 
            BEGIN
		
                SELECT  earned_premium ,
                        earned_commission ,
                        ceded_earned_premium ,
                        ceded_earned_commission ,
                        source
                INTO    AW_STG.validate.darwin_earnings
                FROM    #results
        
                EXEC etl.support.send_alert 'darwin_earnings_audit'
                
            END	
						
		--------------------------						
						
			/*Gather info for validation_controller*/
		
        SELECT  @v_max_valid_data_datetime = sql_date
        FROM    etl..day
        WHERE   today = 1
		
        SET @v_process_end_datetime = CURRENT_TIMESTAMP

            /*Update validation_controller:*/
                       
        EXEC etl.dbo.update_validation_controller @ps_process_name = @v_process_name,
            @pdt_max_valid_data_datetime = @v_max_valid_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @ps_comment = NULL, @pn_max_valid_id = @v_max_valid_id							
						
    END TRY

    BEGIN CATCH

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

			/*Update validation_controller:*/

        EXEC etl.dbo.update_validation_controller @ps_process_name = @v_process_name,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_max_valid_data_datetime = @v_max_valid_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @ps_comment = @v_user_message,
            @ps_error_message = @v_user_message

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

