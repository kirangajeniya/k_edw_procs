-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_PolicyLocation


CREATE PROCEDURE [Websure].[usp_load_PolicyLocation]
AS 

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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 


					TRUNCATE TABLE EDW_Staging.Websure.PolicyLocation;
					
					INSERT  INTO EDW_Staging.Websure.PolicyLocation
                    ( PolicyID,
					LocationID,
					Address,
					PostCode,
					TradeCategoryCode, 
					TradeCategory,
					MainTradeCode,
					MainTrade,
					SubTradeCode,
					SubTrade,
					UsePolicyAddress,
					DeleteAtRenewal,
					TaxCountry,
					EntityName,
					CountryCode
                    )
					SELECT 
					loc.PolicyID,
					loc.LocationID,
					Address,
					PostCode,
					CASE WHEN ExtraInfo1 = '' THEN '-9999' ELSE ISNULL(loc.ExtraInfo1, '-9999') END AS TradeCategoryCode, 
					ISNULL(lkp1.Name, 'Uncoded') AS TradeCategory,
					CASE WHEN ExtraInfo2 = '' THEN '-9999' ELSE ISNULL(loc.ExtraInfo2, '-9999') END AS MainTradeCode,
					ISNULL(lkp2.Name, 'Uncoded') AS MainTrade,
					CASE WHEN ExtraInfo3 = '' THEN '-9999' ELSE ISNULL(loc.ExtraInfo3, '-9999') END AS SubTradeCode,
					ISNULL(lkp3.Name, 'Uncoded') AS SubTrade,
					UsePolicyAddress,
					DeleteAtRenewal,
					TaxCountry,
					EntityName,
					loc.CountryCode
					FROM    AW_STG.[websure].[tblPolicyLocation] loc
					-- ONLY KEEP LATEST LINENUMBERS
					INNER JOIN (SELECT MAX(LineNumber) AS LineNumber, PolicyID
								FROM AW_STG.[websure].[tblPolicyLocation]
								GROUP BY PolicyID) maxlinenum
					ON loc.LineNumber = maxlinenum.LineNumber AND loc.PolicyID = maxlinenum.PolicyID
					LEFT JOIN [AW_STG].[websure].[qryEDW_Lookup] lkp1 ON loc.ExtraInfo1 = lkp1.Code AND lkp1.ListID = 'Industry' 
					LEFT JOIN [AW_STG].[websure].[qryEDW_Lookup] lkp2 ON loc.ExtraInfo2 = lkp2.Code AND lkp2.ListID = 'Trades' 
					LEFT JOIN [AW_STG].[websure].[qryEDW_Lookup] lkp3 ON loc.ExtraInfo3 = lkp3.Code AND lkp3.ListID = 'SubTrades' 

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

        SET @vs_user_message = 'Error: Loading table_name between '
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
