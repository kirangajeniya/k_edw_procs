-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_sect


/*

SELECT * FROM dbo.ATT_ASLOB_EDW t

SELECT * FROM EDW_PREPROD.dbo.ATT_SECT WHERE BE_ID = '108168851' ORDER BY START_DATE DESC

INSERT EDW_PREPROD.dbo.ATT_SECT (BE_ID, START_DATE, END_DATE, BE_NAME, SECT_CD) SELECT 
BE_ID, START_DATE, END_DATE, BE_NAME, SECT_CD
FROM sandbox.dbo.EDW_PREPROD_dbo_ATT_SECT WHERE end_date = '12-31-9999'

108168851	2019-01-28 19:46:42.000	2019-01-29 00:51:17.000	PRIMARY / EXCESS POSI	C2EC4E

--SELECT * INTO sandbox.dbo.EDW_PREPROD_dbo_ATT_SECT FROM EDW_PREPROD.dbo.ATT_SECT
--DELETE EDW_PREPROD.dbo.ATT_SECT WHERE end_date != '12-31-9999'

SELECT SECT_CD, COUNT(*) FROM EDW_PREPROD.dbo.ATT_SECT GROUP BY SECT_CD HAVING COUNT(*) > 1 ORDER BY SECT_CD

SELECT * FROM EDW_PREPROD.dbo.ATT_SECT WHERE SECT_CD = 'C2FC4B'
SELECT * FROM EDW_PREPROD.cognos.ATT_SECT WHERE SECT_CD = 'C2FC4B'
exec EDW_PREPROD.dbo.usp_load_att_sect
*/

CREATE PROCEDURE dbo.usp_load_att_sect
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
			
            MERGE dbo.att_sect t
            USING
                 ( SELECT   old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            [SECT_CD],
                            a.old_be_id
                  FROM      [cognos].[att_sect] a
                  WHERE     a.end_date = '12-31-9999' 
				  --AND       a.START_DATE >= @v_last_good_build_date-2
                ) AS s
            ON t.BE_ID = s.old_be_id
            WHEN MATCHED 
				THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         [SECT_CD] = s.[SECT_CD]
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         [SECT_CD]
						)
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.[SECT_CD]
						);						 			 
          
		delete from [EDW_PREPROD].[dbo].att_sect where be_id in (
				select be_id from [EDW_PREPROD].[dbo].att_sect edw
				where edw.[SECT_CD] in (
				SELECT 
					   [SECT_CD] 
				  FROM [EDW_PREPROD].[dbo].att_sect
				  where end_date = '12/31/9999' and [SECT_CD] <> 'NOOID'
				  group by [SECT_CD] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].att_sect x where x.[SECT_CD] = edw.[SECT_CD] and x.be_id not like 'P%'))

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

