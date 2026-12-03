-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_payee_edw


CREATE PROCEDURE [dbo].[usp_load_map_payee_edw] AS 

SET NOCOUNT ON;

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
        @vs_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN TRY 

        BEGIN TRANSACTION; 

		MERGE dbo.MAP_PAYEE_EDW t USING
                ( SELECT    old_be_id AS [BE_ID] ,
                            [start_date] ,
                            [end_date] ,
                            old_be_id AS [PAYEE] ,
                            be_name AS [PAYEE_NAME] ,
                            [payee_cd] ,
                            [payee_am_best_rating] ,
                            [payee_legel_nm] ,
                            [payee_st] ,
                            [payee_post_cd] ,
                            [payee_addr_ln_2] ,
                            [payee_fort_500] ,
                            [payee_fax_nbr] ,
                            [payee_ann_rev] ,
                            [payee_ticker] ,
                            [payee_d_and_b] ,
                            [payee_naic] ,
                            [payee_addr_ln_5] ,
                            [payee_addr] ,
                            [payee_reg] ,
                            [payee_mkt_cap] ,
                            [payee_addr_ln_1] ,
                            [payee_phone_nbr] ,
                            [payee_addr_ln_4] ,
                            [payee_addr_ln_3] ,
                            [payee_addr_nm] ,
                            [payee_ctry] ,
                            [payee_sic_cd] ,
                            'Uncoded' AS PAYEE_TAX_ID,
							old_be_ID
                  FROM      cognos.att_payee a
                  WHERE     end_date = '12/31/9999'
                  AND       START_DATE>=@v_last_good_build_date-2) as s
				On t.be_id=s.Old_Be_ID
			WHEN MATCHED THEN
			Update
			Set	
				START_DATE =s.start_date,
                END_DATE =s.end_date,
                PAYEE =s.payee,
                PAYEE_NAME=s.payee_name ,
                PAYEE_CD =s.payee_cd,
                PAYEE_AM_BEST_RATING=s.PAYEE_AM_BEST_RATING ,
                PAYEE_LEGEL_NM=s.PAYEE_LEGEL_NM ,
                PAYEE_ST=s.Payee_st ,
                PAYEE_POST_CD=s.payee_post_cd ,
                PAYEE_ADDR_LN_2=s.PAYEE_ADDR_LN_2 ,
                PAYEE_FORT_500=s. PAYEE_FORT_500 ,
                PAYEE_FAX_NBR =s.PAYEE_FAX_NBR,
                PAYEE_ANN_REV =s.PAYEE_ANN_REV,
                PAYEE_TICKER=s.payee_Ticker ,
                PAYEE_D_AND_B=s.PAYEE_D_AND_B ,
                PAYEE_NAIC=s.PAYEE_NAIC ,
                PAYEE_ADDR_LN_5 = s.PAYEE_ADDR_LN_5,
                PAYEE_ADDR =s.PAYEE_ADDR,
                PAYEE_REG =s.PAYEE_REG,
                PAYEE_MKT_CAP =s.PAYEE_MKT_CAP,
                PAYEE_ADDR_LN_1=s.PAYEE_ADDR_LN_1 ,
                PAYEE_PHONE_NBR=s.PAYEE_PHONE_NBR ,
                PAYEE_ADDR_LN_4=s. PAYEE_ADDR_LN_4 ,
                PAYEE_ADDR_LN_3=s.PAYEE_ADDR_LN_3 ,
                PAYEE_ADDR_NM=s.PAYEE_ADDR_NM ,
                PAYEE_CTRY=s.PAYEE_CTRY ,
                PAYEE_SIC_CD=s.PAYEE_SIC_CD ,
                PAYEE_TAX_ID=s.PAYEE_TAX_ID
		
			WHEN	NOT MATCHED 
			THEN		 
			INSERT  
					( BE_ID ,
					  START_DATE ,
					  END_DATE ,
					  PAYEE ,
					  PAYEE_NAME ,
					  PAYEE_CD ,
					  PAYEE_AM_BEST_RATING ,
					  PAYEE_LEGEL_NM ,
					  PAYEE_ST ,
					  PAYEE_POST_CD ,
					  PAYEE_ADDR_LN_2 ,
					  PAYEE_FORT_500 ,
					  PAYEE_FAX_NBR ,
					  PAYEE_ANN_REV ,
					  PAYEE_TICKER ,
					  PAYEE_D_AND_B ,
					  PAYEE_NAIC ,
					  PAYEE_ADDR_LN_5 ,
					  PAYEE_ADDR ,
					  PAYEE_REG ,
					  PAYEE_MKT_CAP ,
					  PAYEE_ADDR_LN_1 ,
					  PAYEE_PHONE_NBR ,
					  PAYEE_ADDR_LN_4 ,
					  PAYEE_ADDR_LN_3 ,
					  PAYEE_ADDR_NM ,
					  PAYEE_CTRY ,
					  PAYEE_SIC_CD ,
					  PAYEE_TAX_ID
					)
					Values
						   (BE_ID ,
							START_DATE ,
							END_DATE ,
							PAYEE ,
							PAYEE_NAME ,
							PAYEE_CD ,
							PAYEE_AM_BEST_RATING ,
							PAYEE_LEGEL_NM ,
							PAYEE_ST ,
							PAYEE_POST_CD ,
							PAYEE_ADDR_LN_2 ,
							PAYEE_FORT_500 ,
							PAYEE_FAX_NBR ,
							PAYEE_ANN_REV ,
							PAYEE_TICKER ,
							PAYEE_D_AND_B ,
							PAYEE_NAIC ,
							PAYEE_ADDR_LN_5 ,
							PAYEE_ADDR ,
							PAYEE_REG ,
							PAYEE_MKT_CAP ,
							PAYEE_ADDR_LN_1 ,
							PAYEE_PHONE_NBR ,
							PAYEE_ADDR_LN_4 ,
							PAYEE_ADDR_LN_3 ,
							PAYEE_ADDR_NM ,
							PAYEE_CTRY ,
							PAYEE_SIC_CD ,
							PAYEE_TAX_ID);

		delete from [EDW_PREPROD].[dbo].MAP_PAYEE_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].MAP_PAYEE_EDW edw
				where edw.[payee_cd] in (
				SELECT 
					   [payee_cd] 
				  FROM [EDW_PREPROD].[dbo].MAP_PAYEE_EDW
				  where end_date = '12/31/9999' and [payee_cd] <> 'NOOID'
				  group by [payee_cd] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].MAP_PAYEE_EDW x where x.[payee_cd] = edw.[payee_cd] and x.be_id not like 'P%'))
										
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

        SET @vs_user_message = 'Error: Loading usp_load_MAP_PAYEE '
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
	
