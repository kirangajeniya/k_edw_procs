-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_CLAIMANT_EDW


CREATE PROCEDURE [dbo].[usp_load_ATT_CLAIMANT_EDW]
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
		            	
 							
			
/******************************************************************************************************************************************************************/
				
		BEGIN TRANSACTION 

			MERGE dbo.ATT_CLAIMANT_EDW t USING 
			
			(SELECT 
					replace(e1.old_be_id,'$NOOID','P0') as be_id,
					e1.START_DATE,
					e1.END_DATE,
					e1.BE_NAME,
					e1.CLMT_CODE,
					e1.CLMT_LGL_NAME,
					e1.CLMT_ADDR_NM,
					e1.CLMT_ADDR,
					e1.CLMT_ADDR_LINE1,
					e1.CLMT_ADDR_LINE2,
					e1.CLMT_ADDR_LINE3,
					e1.CLMT_ADDR_LINE4,
					e1.CLMT_ADDR_LINE5,
					e1.CLMT_D_AND_B,
					e1.CLMT_DOM_RGN_CD,
					e1.CLMT_DOM_REG_NM,
					e1.CLMT_DOM_CTRY_CD,
					e1.CLMT_DOM_CTRY_NM,
					e1.CLMT_DOM_ST_CD,
					e1.CLMT_DOM_ST_NM,
					e1.CLMT_POST_CD,
					e1.CLMT_FORTUNE_500,
					e1.CLMT_NAIC,
					e1.CLMT_MKT_CAP,
					e1.CLMT_ANN_REV,
					e1.CLMT_PHONE_NBR,
					e1.CLMT_FAX_NBR,
					e1.CLMT_SIC_CD,
					e1.old_be_id 
			FROM	cognos.ATT_CLAIMANT e1
			WHERE	e1.END_DATE = '9999-12-31'
			AND     e1.START_DATE>=@v_last_good_build_date-2) s
			ON t.be_id=s.Old_Be_ID

			WHEN MATCHED 
			THEN
			Update
			Set 
					START_DATE=s.START_DATE,
					END_DATE=s.end_date,
					BE_NAME=s.be_name,
					CLMT_CODE=s.clmt_code,
					CLMT_LGL_NAME=s.CLMT_LGL_NAME,
					CLMT_ADDR_NM=s.CLMT_ADDR_NM,
					CLMT_ADDR=s.CLMT_ADDR,
					CLMT_ADDR_LINE1=s.CLMT_ADDR_LINE1,
					CLMT_ADDR_LINE2=s.CLMT_ADDR_LINE2,
					CLMT_ADDR_LINE3=s.CLMT_ADDR_LINE3,
					CLMT_ADDR_LINE4=s.CLMT_ADDR_LINE4,
					CLMT_ADDR_LINE5=s.CLMT_ADDR_LINE5,
					CLMT_D_AND_B=s.CLMT_D_AND_B,
					CLMT_DOM_RGN_CD=s.CLMT_DOM_RGN_CD,
					CLMT_DOM_REG_NM=s.CLMT_DOM_REG_NM,
					CLMT_DOM_CTRY_CD=s.CLMT_DOM_CTRY_CD,
					CLMT_DOM_CTRY_NM=s.CLMT_DOM_CTRY_NM,
					CLMT_DOM_ST_CD=s.CLMT_DOM_ST_CD,
					CLMT_DOM_ST_NM=s.CLMT_DOM_ST_NM,
					CLMT_POST_CD=s.CLMT_POST_CD,
					CLMT_FORTUNE_500=s.CLMT_FORTUNE_500,
					CLMT_NAIC=s.CLMT_NAIC,
					CLMT_MKT_CAP=s.CLMT_MKT_CAP,
					CLMT_ANN_REV=s.CLMT_ANN_REV,
					CLMT_PHONE_NBR=s.CLMT_PHONE_NBR,
					CLMT_FAX_NBR=s.CLMT_FAX_NBR,
					CLMT_SIC_CD=s.CLMT_SIC_CD

				WHEN	NOT MATCHED 
				THEN
				INSERT (
			    BE_ID,
			    START_DATE,
			    END_DATE,
			    BE_NAME,
			    CLMT_CODE,
			    CLMT_LGL_NAME,
			    CLMT_ADDR_NM,
			    CLMT_ADDR,
			    CLMT_ADDR_LINE1,
			    CLMT_ADDR_LINE2,
			    CLMT_ADDR_LINE3,
			    CLMT_ADDR_LINE4,
			    CLMT_ADDR_LINE5,
			    CLMT_D_AND_B,
			    CLMT_DOM_RGN_CD,
			    CLMT_DOM_REG_NM,
			    CLMT_DOM_CTRY_CD,
			    CLMT_DOM_CTRY_NM,
			    CLMT_DOM_ST_CD,
			    CLMT_DOM_ST_NM,
			    CLMT_POST_CD,
			    CLMT_FORTUNE_500,
			    CLMT_NAIC,
			    CLMT_MKT_CAP,
			    CLMT_ANN_REV,
			    CLMT_PHONE_NBR,
			    CLMT_FAX_NBR,
			    CLMT_SIC_CD
			)
			Values
			(replace(s.old_be_id,'$NOOID','P0'),
					s.START_DATE,
					s.END_DATE,
					s.BE_NAME,
					s.CLMT_CODE,
					s.CLMT_LGL_NAME,
					s.CLMT_ADDR_NM,
					s.CLMT_ADDR,
					s.CLMT_ADDR_LINE1,
					s.CLMT_ADDR_LINE2,
					s.CLMT_ADDR_LINE3,
					s.CLMT_ADDR_LINE4,
					s.CLMT_ADDR_LINE5,
					s.CLMT_D_AND_B,
					s.CLMT_DOM_RGN_CD,
					s.CLMT_DOM_REG_NM,
					s.CLMT_DOM_CTRY_CD,
					s.CLMT_DOM_CTRY_NM,
					s.CLMT_DOM_ST_CD,
					s.CLMT_DOM_ST_NM,
					s.CLMT_POST_CD,
					s.CLMT_FORTUNE_500,
					s.CLMT_NAIC,
					s.CLMT_MKT_CAP,
					s.CLMT_ANN_REV,
					s.CLMT_PHONE_NBR,
					s.CLMT_FAX_NBR,
					S.CLMT_SIC_CD);

		delete from [EDW_PREPROD].[dbo].ATT_CLAIMANT_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].ATT_CLAIMANT_EDW edw
				where edw.CLMT_CODE in (
				SELECT 
					   CLMT_CODE 
				  FROM [EDW_PREPROD].[dbo].ATT_CLAIMANT_EDW
				  where end_date = '12/31/9999' and CLMT_CODE <> 'NOOID'
				  group by CLMT_CODE 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].ATT_CLAIMANT_EDW x where x.CLMT_CODE = edw.CLMT_CODE and x.be_id not like 'P%'))


/******************************************************************************************************************************************************************/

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

            SET @v_user_message = 'Error: Loading ATT_CLAIMANT_EDW table failed'
                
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

