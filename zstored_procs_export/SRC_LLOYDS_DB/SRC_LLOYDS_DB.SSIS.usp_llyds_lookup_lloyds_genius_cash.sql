-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_genius_cash


CREATE PROCEDURE SSIS.usp_llyds_lookup_lloyds_genius_cash
AS /**********************************************************************************
**     Name:    usp_llyds_lookup_lloyds_genius_cash
**     Desc:    Build lookup table for Lloyds GENIUS transactions, installments and cash allocations	
**     Tables:  EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_CASH
**
**
**		Date:       		Author:         Description:
**		----------			------------    ------------------------------------
**		21st August 2012	Paul Creedon	initial load			
**		02nd Feb 2015		Tom Quinn		AWAL Logic
**********************************************************************************/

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
    SET @v_process_name = 'SSIS.usp_llyds_lookup_lloyds_genius_cash'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */
			
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_CASH;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_GENIUS_CASH
                ( [PolicyReference] ,
                  [InstallmentNumber] ,
                  [InstallmentDueDate] ,
                  [PaymentStatus] ,
                  [FullPaidDate] ,
                  [transaction_origin] ,
                  [total_usd] ,
                  [paid_usd] ,
                  [sett_ex_diff_usd] ,
                  [write_off_usd] ,
                  [amount_remaining_usd] ,
                  [orig_ccy] ,
                  [total_orig] ,
                  [paid_orig] ,
                  [write_off_orig] ,
                  [amount_remaining_orig] ,
                  [settlement_due_date] ,
                  [last_allocation_date]
                )
                SELECT  RTRIM(ZUMA.MAPORF) AS PolicyReference ,
                        ZSE1.E1QTIN AS InstallmentNumber ,
                        CASE WHEN ZSE1.E1DUDT = 0 THEN NULL
                             ELSE CONVERT(DATETIME, SUBSTRING(CAST(ZSE1.E1DUDT AS VARCHAR(20)),
                                                              6, 2) + '/'
                                  + SUBSTRING(CAST(ZSE1.E1DUDT AS VARCHAR(20)),
                                              4, 2) + '/'
                                  + CASE SUBSTRING(CAST(ZSE1.E1DUDT AS VARCHAR(20)),
                                                   1, 1)
                                      WHEN '1' THEN '20'
                                      ELSE '19'
                                    END
                                  + SUBSTRING(CAST(ZSE1.E1DUDT AS VARCHAR(20)),
                                              2, 2), 103)
                        END AS InstallmentDueDate ,
                        CASE ZSE1.E1E1PS
                          WHEN '1' THEN 'Unpaid'
                          WHEN '2' THEN 'Fully Paid'
                          WHEN '3' THEN 'Partly Paid'
                          ELSE ''
                        END AS PaymentStatus ,
                        CASE WHEN ZSE1.E1E1D3 = 0 THEN NULL
                             ELSE CONVERT(DATETIME, SUBSTRING(CAST(ZSE1.E1E1D3 AS VARCHAR(20)),
                                                              6, 2) + '/'
                                  + SUBSTRING(CAST(ZSE1.E1E1D3 AS VARCHAR(20)),
                                              4, 2) + '/'
                                  + CASE SUBSTRING(CAST(ZSE1.E1E1D3 AS VARCHAR(20)),
                                                   1, 1)
                                      WHEN '1' THEN '20'
                                      ELSE '19'
                                    END
                                  + SUBSTRING(CAST(ZSE1.E1E1D3 AS VARCHAR(20)),
                                              2, 2), 103)
                        END AS FullPaidDate ,
                        E5E0F8 AS transaction_origin ,
                        E5TARA AS total_usd ,
                        E5TARE AS paid_usd ,
                        E5E5AB AS sett_ex_diff_usd ,
                        E5E5AA AS write_off_usd ,
                        E5TARA - E5TARE - E5E5AB - E5E5AA AS amount_remaining_usd ,
                        E5M1CD AS orig_ccy ,
                        E5TARC AS total_orig ,
                        E5TARH AS paid_orig ,
                        E5E5A7 AS write_off_orig ,
                        E5TARC - E5TARH - E5E5A7 AS amount_remaining_orig ,
                        CASE WHEN E5SIDT = 0 THEN NULL
                             ELSE CONVERT(DATETIME, SUBSTRING(CAST(E5SIDT AS VARCHAR(20)),
                                                              6, 2) + '/'
                                  + SUBSTRING(CAST(E5SIDT AS VARCHAR(20)), 4,
                                              2) + '/'
                                  + CASE SUBSTRING(CAST(E5SIDT AS VARCHAR(20)),
                                                   1, 1)
                                      WHEN '1' THEN '20'
                                      ELSE '19'
                                    END
                                  + SUBSTRING(CAST(E5SIDT AS VARCHAR(20)), 2,
                                              2), 103)
                        END AS settlement_due_date ,
                        CASE WHEN E5E5D2 = 0 THEN NULL
                             ELSE CONVERT(DATETIME, SUBSTRING(CAST(E5E5D2 AS VARCHAR(20)),
                                                              6, 2) + '/'
                                  + SUBSTRING(CAST(E5E5D2 AS VARCHAR(20)), 4,
                                              2) + '/'
                                  + CASE SUBSTRING(CAST(E5E5D2 AS VARCHAR(20)),
                                                   1, 1)
                                      WHEN '1' THEN '20'
                                      ELSE '19'
                                    END
                                  + SUBSTRING(CAST(E5E5D2 AS VARCHAR(20)), 2,
                                              2), 103)
                        END AS last_allocation_date
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSEO ON ZSEO.E0MANU = ZUMA.MAMANU
                                                              AND ZSEO.E0MASE = ZUMA.MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1 ON ZSE1.E1E0CD = ZSEO.E0E0CD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSEO.E0E0CD = ZSE5.E5E0CD
                WHERE   MACNCD IN ( 'AWLL', 'AWAL' )
                        AND E5GRII = 1 --gross r/i indicator = gross
			
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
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
                ROLLBACK TRANSACTION;
            END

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

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


