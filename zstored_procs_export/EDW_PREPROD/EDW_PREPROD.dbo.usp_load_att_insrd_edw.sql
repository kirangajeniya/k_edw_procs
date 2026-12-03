-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_insrd_edw


CREATE PROCEDURE dbo.usp_load_att_insrd_edw
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME; 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 

            MERGE dbo.ATT_INSRD_EDW t
            USING
                 ( SELECT   old_be_id AS be_id ,
							[START_DATE],
							[END_DATE],
							[BE_NAME],
							[INSRD_CD],
							[INSRD_REG],
							[INSRD_CTRY],
							[INSRD_ST],
							[INSRD_NAIC],
							[INSRD_LEGAL_NM],
							[INSRD_ADDR_NM],
							[INSRD_ADDR],
							[INSRED_POSTAL_CD],
							[INSRD_FORTUNE_500],
							[INSRD_MKT_CAP],
							[INSRD_ANN_REV],
							[INSRD_D_AND_B],
							[INSRD_PHONE_NBR],
							[INSRD_FAX_NBR],
							[INSRD_TICKER],
							[INSRD_AM_BEST],
                            a.old_be_id
                  FROM      [cognos].[ATT_INSRD] a
                  WHERE     a.end_date = '12-31-9999' 
				  AND       a.START_DATE >= @v_last_good_build_date-2
                ) AS s
            ON t.BE_ID = s.old_be_id
            WHEN MATCHED
				THEN
                UPDATE SET	
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         [INSRD_CD] = s.[INSRD_CD] ,
                         [INSRD_REG] = s.[INSRD_REG] ,
                         [INSRD_CTRY] = s.[INSRD_CTRY] ,
                         [INSRD_ST] = s.[INSRD_ST] ,
                         [INSRD_NAIC] = s.[INSRD_NAIC] ,
                         [INSRD_LEGAL_NM] = s.[INSRD_LEGAL_NM] ,
                         [INSRD_ADDR_NM] = s.[INSRD_ADDR_NM] ,
                         [INSRD_ADDR] = s.[INSRD_ADDR] ,
                         [INSRED_POSTAL_CD] = s.[INSRED_POSTAL_CD] ,
                         [INSRD_FORTUNE_500] = s.[INSRD_FORTUNE_500] ,
                         [INSRD_MKT_CAP] = s.[INSRD_MKT_CAP] ,
                         [INSRD_ANN_REV] = s.[INSRD_ANN_REV] ,
                         [INSRD_D_AND_B] = s.[INSRD_D_AND_B] ,
                         [INSRD_PHONE_NBR] = s.[INSRD_PHONE_NBR] ,
                         [INSRD_FAX_NBR] = s.[INSRD_FAX_NBR],	
                         [INSRD_TICKER] = s.[INSRD_TICKER],	
                         [INSRD_AM_BEST] = s.[INSRD_AM_BEST]
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
						[INSRD_CD],
						[INSRD_REG],
						[INSRD_CTRY],
						[INSRD_ST],
						[INSRD_NAIC],
						[INSRD_LEGAL_NM],
						[INSRD_ADDR_NM],
						[INSRD_ADDR],
						[INSRED_POSTAL_CD],
						[INSRD_FORTUNE_500],
						[INSRD_MKT_CAP],
						[INSRD_ANN_REV],
						[INSRD_D_AND_B],
						[INSRD_PHONE_NBR],
						[INSRD_FAX_NBR],
						[INSRD_TICKER],
						[INSRD_AM_BEST]
						)
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
						s.[INSRD_CD],
						s.[INSRD_REG],
						s.[INSRD_CTRY],
						s.[INSRD_ST],
						s.[INSRD_NAIC],
						s.[INSRD_LEGAL_NM],
						s.[INSRD_ADDR_NM],
						s.[INSRD_ADDR],
						s.[INSRED_POSTAL_CD],
						s.[INSRD_FORTUNE_500],
						s.[INSRD_MKT_CAP],
						s.[INSRD_ANN_REV],
						s.[INSRD_D_AND_B],
						s.[INSRD_PHONE_NBR],
						s.[INSRD_FAX_NBR],
						s.[INSRD_TICKER],
						s.[INSRD_AM_BEST]
						);

		delete from [EDW_PREPROD].[dbo].ATT_INSRD_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].ATT_INSRD_EDW edw
				where edw.[INSRD_CD] in (
				SELECT 
					   [INSRD_CD] 
				  FROM [EDW_PREPROD].[dbo].ATT_INSRD_EDW
				  where end_date = '12/31/9999' and [INSRD_CD] <> 'NOOID'
				  group by [INSRD_CD] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].ATT_INSRD_EDW x where x.[INSRD_CD] = edw.[INSRD_CD] and x.be_id not like 'P%'))

/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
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

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END

