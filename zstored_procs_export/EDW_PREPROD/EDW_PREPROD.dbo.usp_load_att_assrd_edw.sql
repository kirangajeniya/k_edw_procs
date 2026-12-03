-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_assrd_edw


CREATE PROCEDURE dbo.usp_load_att_assrd_edw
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

				update cognos
				set old_be_id = assrd.be_id
				FROM [EDW_PREPROD].cognos.[ATT_ASSRD] cognos
				inner join [EDW_PREPROD].[dbo].att_assrd assrd on cognos.[ASSRD_CD] collate database_default = assrd.[ASSRD_CD] and assrd.end_date = '12/31/9999'
				where cognos.end_date = '12/31/9999' and assrd.ASSRD_CD is not null and cognos.old_be_id <> assrd.be_id

				MERGE dbo.ATT_ASSRD_EDW t
				USING
					 ( SELECT   old_be_id AS be_id ,
							    [START_DATE],
							    [END_DATE],
							    [BE_NAME],
								[ASSRD_CD],
								[ASSRD_ADDR_1],
								[ASSRD_ADDR_2],
								[ASSRD_ADDR_3],
								[ASSRD_ADDR_4],
								[ASSRD_ADDR_5],
								[ASSRD_REG],
								[ASSRD_CTRY],
								[ASSRD_ST],
								[ASSRD_NAIC],
								[ASSRD_LEGAL_NM],
								[ASSRD_ADDR_NM],
								[ASSRD_ADDR],
								[ASSRD_POSTAL_CD],
								[ASSRD_FORTUNE_500],
								[ASSRD_MKT_CAP],
								[ASSRD_ANN_REV],
								[ASSRD_D_AND_B],
								[ASSRD_PHONE_NBR],
								[ASSRD_TICKER],
								[ASSRD_AM_BEST],
								[ASSRD_NFP_FLG],
								[ASSRD_FAX_NBR],
								[ASSURED_GENERAL_1],
								[ASSURED_GENERAL_2],
								[ASSURED_TOTAL_REVENUE],
								[ASSR_RPII_FLG],
								a.old_be_id
                  FROM      [cognos].[ATT_ASSRD] a
                  WHERE     a.end_date = '12-31-9999' 
				   AND a.START_DATE >= @v_last_good_build_date-2
				  ) AS s
				  ON t.BE_ID = s.old_be_id 
				  WHEN MATCHED
					  THEN
					  UPDATE SET 
							[START_DATE]			= s.[START_DATE],	
							[END_DATE]				= s.[END_DATE],
							[BE_NAME]				= s.[BE_NAME],	
							[ASSRD_CD]				= s.[ASSRD_CD],	
							[ASSRD_ADDR_1]			= s.[ASSRD_ADDR_1],	
							[ASSRD_ADDR_2]			= s.[ASSRD_ADDR_2],	
							[ASSRD_ADDR_3]			= s.[ASSRD_ADDR_3],	
							[ASSRD_ADDR_4]			= s.[ASSRD_ADDR_4],	
							[ASSRD_ADDR_5]			= s.[ASSRD_ADDR_5],	
							[ASSRD_REG]				= s.[ASSRD_REG],	
							[ASSRD_CTRY]			= s.[ASSRD_CTRY],	
							[ASSRD_ST]				= s.[ASSRD_ST],	
							[ASSRD_NAIC]			= s.[ASSRD_NAIC],	
							[ASSRD_LEGAL_NM]		= s.[ASSRD_LEGAL_NM],	
							[ASSRD_ADDR_NM]			= s.[ASSRD_ADDR_NM],	
							[ASSRD_ADDR]			= s.[ASSRD_ADDR],	
							[ASSRD_POSTAL_CD]		= s.[ASSRD_POSTAL_CD],	
							[ASSRD_FORTUNE_500]		= s.[ASSRD_FORTUNE_500],	
							[ASSRD_MKT_CAP]			= s.[ASSRD_MKT_CAP],	
							[ASSRD_ANN_REV]			= s.[ASSRD_ANN_REV],	
							[ASSRD_D_AND_B]			= s.[ASSRD_D_AND_B],	
							[ASSRD_PHONE_NBR]		= s.[ASSRD_PHONE_NBR],	
							[ASSRD_TICKER]			= s.[ASSRD_TICKER],	
							[ASSRD_AM_BEST]			= s.[ASSRD_AM_BEST],	
							[ASSRD_NFP_FLG]			= s.[ASSRD_NFP_FLG],	
							[ASSRD_FAX_NBR]			= s.[ASSRD_FAX_NBR],	
							[ASSURED_GENERAL_1]		= s.[ASSURED_GENERAL_1],	
							[ASSURED_GENERAL_2]		= s.[ASSURED_GENERAL_2],	
							[ASSURED_TOTAL_REVENUE]	= s.[ASSURED_TOTAL_REVENUE],	
							[ASSR_RPII_FLG]			= s.[ASSR_RPII_FLG]
					WHEN NOT MATCHED THEN
					INSERT ( [BE_ID]
							,[START_DATE]
							,[END_DATE]
							,[BE_NAME]
							,[ASSRD_CD]
							,[ASSRD_ADDR_1]
							,[ASSRD_ADDR_2]
							,[ASSRD_ADDR_3]
							,[ASSRD_ADDR_4]
							,[ASSRD_ADDR_5]
							,[ASSRD_REG]
							,[ASSRD_CTRY]
							,[ASSRD_ST]
							,[ASSRD_NAIC]
							,[ASSRD_LEGAL_NM]
							,[ASSRD_ADDR_NM]
							,[ASSRD_ADDR]
							,[ASSRD_POSTAL_CD]
							,[ASSRD_FORTUNE_500]
							,[ASSRD_MKT_CAP]
							,[ASSRD_ANN_REV]
							,[ASSRD_D_AND_B]
							,[ASSRD_PHONE_NBR]
							,[ASSRD_TICKER]
							,[ASSRD_AM_BEST]
							,[ASSRD_NFP_FLG]
							,[ASSRD_FAX_NBR]
							,[ASSURED_GENERAL_1]
							,[ASSURED_GENERAL_2]
							,[ASSURED_TOTAL_REVENUE]
							,[ASSR_RPII_FLG]
						)
						 VALUES (	s.be_id ,
									s.START_DATE ,
									s.END_DATE ,
									s.BE_NAME ,	
									s.[ASSRD_CD],
									s.[ASSRD_ADDR_1],
									s.[ASSRD_ADDR_2],
									s.[ASSRD_ADDR_3],
									s.[ASSRD_ADDR_4],
									s.[ASSRD_ADDR_5],
									s.[ASSRD_REG],
									s.[ASSRD_CTRY],
									s.[ASSRD_ST],
									s.[ASSRD_NAIC],
									s.[ASSRD_LEGAL_NM],
									s.[ASSRD_ADDR_NM],
									s.[ASSRD_ADDR],
									s.[ASSRD_POSTAL_CD],
									s.[ASSRD_FORTUNE_500],
									s.[ASSRD_MKT_CAP],
									s.[ASSRD_ANN_REV],
									s.[ASSRD_D_AND_B],
									s.[ASSRD_PHONE_NBR],
									s.[ASSRD_TICKER],
									s.[ASSRD_AM_BEST],
									s.[ASSRD_NFP_FLG],
									s.[ASSRD_FAX_NBR],
									s.[ASSURED_GENERAL_1],
									s.[ASSURED_GENERAL_2],
									s.[ASSURED_TOTAL_REVENUE],
									s.[ASSR_RPII_FLG]
								);

		delete from [EDW_PREPROD].[dbo].ATT_ASSRD_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].ATT_ASSRD_EDW edw
				where edw.ASSRD_CD collate Latin1_General_CI_AS in (
				SELECT 
					   ASSRD_CD collate Latin1_General_CI_AS
				  FROM [EDW_PREPROD].[dbo].ATT_ASSRD_EDW
				  where end_date = '12/31/9999' and ASSRD_CD <> 'NOOID'
				  group by ASSRD_CD collate Latin1_General_CI_AS
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].ATT_ASSRD_EDW x where x.ASSRD_CD = edw.ASSRD_CD and x.be_id not like 'P%'))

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

