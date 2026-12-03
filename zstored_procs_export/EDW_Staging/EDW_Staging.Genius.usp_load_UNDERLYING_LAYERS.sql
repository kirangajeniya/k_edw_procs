-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_UNDERLYING_LAYERS



CREATE   PROCEDURE  [Genius].[usp_load_UNDERLYING_LAYERS]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		04/29/2020	RMG           Created the stored proc
**								
**************************************************************************************************/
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

		TRUNCATE TABLE [genius].[UNDERLYING_LAYERS]        


            INSERT  INTO [Genius].[UNDERLYING_LAYERS]
                    ( [UL_SECT_DETL_CD] ,
                      [UL_VERS_NBR] ,
                      [UL_START_DT] ,
                      [UL_END_DT] ,
                      [UL_DESC] ,
                      [UL_CARRIER] ,
                      [UL_PLCY_NBR] ,
                      [UL_LIMIT] ,
                      [UL_PLCY_LIMIT_CURR] ,
                      [UL_ATTACH] ,
                      [UL_PLCY_ATTACH_CURR] ,
                      [UL_PREM] ,
                      [UL_PLCY_PREM_CURR] ,
                      [UL_EFF_DT] ,
                      [UL_EXP_DT] ,
                      [UL_LIMIT_PER_LOC] ,
                      [UL_LIMIT_PER_LOC_VAL] ,
                      [UL_DEF_IO] ,
                      [UL_DEF_IO_VAL] ,
                      [UL_GN] ,
                      [UL_GN_VAL] ,
                      [UL_RT_PER_MLLN] ,
                      [UL_RT_PER_MLLN_CURR] ,
                      [UL_TRANS_DT] ,
                      [UL_CD] ,
                      [UL_FF] ,
                      [MASTER_PLCY_NBR]
                    )
                    SELECT  RTRIM(LTRIM(CAELD.LDMANU))
                            + RTRIM(LTRIM(CAELD.LDMASE))
                            + RTRIM(LTRIM(CAELD.LDRKRS))
                            + RTRIM(LTRIM(CAELD.LDSDSQ)) AS UL_SECT_DETL_CD ,
                            RTRIM(LTRIM(CAELV.LVVERS)) AS UL_VERS_NBR ,
                            EDW_Staging.dbo.udfOconv(CAELV.LVLYSD) AS UL_START_DT ,
                            EDW_Staging.dbo.udfOconv(CAELV.LVLYED) AS UL_END_DT ,
                            RTRIM(LTRIM(CAELD.LDRECD)) AS UL_DESC ,
                            RTRIM(LTRIM(CAELD.LDDCMP)) AS UL_CARRIER ,
                            CASE WHEN ( CAELD.LDGPRE IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDGPRE)) = ''
                                      ) THEN '-9999'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDGPRE)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_PLCY_NBR ,
                            RTRIM(LTRIM(CAELD.LDLYLT)) AS UL_LIMIT ,
                            CASE WHEN ( CAELD.LDLLCY IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDLLCY)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDLLCY)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_PLCY_LIMIT_CURR ,
                            RTRIM(LTRIM(CAELD.LDATLT)) AS UL_ATTACH ,
                            CASE WHEN ( CAELD.LDALCY IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDALCY)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDALCY)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_PLCY_ATTACH_CURR ,
                            CASE WHEN LEFT(RTRIM(LTRIM(CAELD.LDDPRM)), 2) = '0.'
                                 THEN SUBSTRING(RTRIM(LTRIM(CAELD.LDDPRM)), 2,
                                                LEN(RTRIM(LTRIM(CAELD.LDDPRM))))
                                 ELSE RTRIM(LTRIM(CAELD.LDDPRM))
                            END AS UL_PREM ,
                            CASE WHEN ( CAELD.LDPMCY IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDPMCY)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDPMCY)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_PLCY_PREM_CURR ,
                            EDW_Staging.dbo.udfOconv(CAELD.LDFMDT) AS UL_EFF_DT ,
                            EDW_Staging.dbo.udfOconv(CAELD.LDTODT) AS UL_EXP_DT ,
                            RTRIM(LTRIM(CAELD.LDDV1L)) AS UL_LIMIT_PER_LOC ,
                            CASE WHEN ( CAELD.LDDV1V IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDDV1V)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDDV1V)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_LIMIT_PER_LOC_VAL ,
                            RTRIM(LTRIM(CAELD.LDDV2L)) AS UL_DEF_IO ,
                            CASE WHEN ( CAELD.LDDV2V IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDDV2V)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDDV2V)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_DEF_IO_VAL ,
                            CASE WHEN ( CAELD.LDDV3L IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDDV3L)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDDV3L)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_GN ,
                            CASE WHEN ( CAELD.LDDV3V IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDDV3V)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(REPLACE(RTRIM(LTRIM(CAELD.LDDV3V)),
                                                      '   ', '  '), '  ', ' ')
                            END AS UL_GN_VAL ,
                            CASE WHEN LEFT(RTRIM(LTRIM(CAELD.LDRTML)), 2) = '0.'
                                 THEN SUBSTRING(RTRIM(LTRIM(CAELD.LDRTML)), 2,
                                                LEN(RTRIM(LTRIM(CAELD.LDRTML))))
                                 ELSE RTRIM(LTRIM(CAELD.LDRTML))
                            END AS UL_RT_PER_MLLN ,
                            CASE WHEN ( CAELD.LDCROL IS NULL
                                        OR RTRIM(LTRIM(CAELD.LDCROL)) = ''
                                      ) THEN 'Uncoded'
                                 ELSE REPLACE(RTRIM(LTRIM(CAELD.LDCROL)), '  ',
                                              ' ')
                            END AS UL_RT_PER_MLLN_CURR ,
                            EDW_Staging.dbo.udfOconv(CAELV.LVLYSD) AS UL_TRANS_DT ,
                            RTRIM(LTRIM(CAELD.LDMANU))
                            + RTRIM(LTRIM(CAELD.LDMASE))
                            + RTRIM(LTRIM(CAELD.LDRKRS))
                            + RTRIM(LTRIM(CAELD.LDSDSQ))
                            + RTRIM(LTRIM(CAELD.LDCVSQ))
                            + RTRIM(LTRIM(CAELD.LDDSQN)) AS UL_CD ,
                            RTRIM(LTRIM(CAELD.LDUSC1)) AS UL_FF ,
                            RTRIM(LTRIM(zuma.MAPORF)) AS MASTER_PLCY_NBR
                    FROM    SRC_GENIUS_DB.dbo.CAELDF00 CAELD
                            INNER JOIN SRC_GENIUS_DB.dbo.CAELVF00 CAELV ON CAELD.LDMANU = CAELV.LVMANU
                                                              AND CAELD.LDMASE = CAELV.LVMASE
                                                              AND CAELD.LDRKRS = CAELV.LVRKRS
                                                              AND CAELD.LDSDSQ = CAELV.LVSDSQ
                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON zuma.MAMANU = CAELD.LDMANU
                                                              AND zuma.MAMASE = CAELD.LDMASE
                    ORDER BY 1 ,
                            2 ,
                            3 ,
                            4 ,
                            5 ,
                            6

IF NOT EXISTS (select * from edw_staging.genius.UNDERLYING_LAYERS where UL_CD = '-9999')
BEGIN

insert into edw_staging.genius.UNDERLYING_LAYERS
                      (UL_CD, UL_SECT_DETL_CD, UL_VERS_NBR, UL_START_DT, UL_END_DT, UL_DESC, UL_CARRIER, UL_PLCY_NBR, UL_LIMIT, 
                      UL_PLCY_LIMIT_CURR, UL_ATTACH, UL_PLCY_ATTACH_CURR, UL_PREM, UL_PLCY_PREM_CURR, UL_EFF_DT, UL_EXP_DT, UL_LIMIT_PER_LOC, 
                      UL_LIMIT_PER_LOC_VAL, UL_DEF_IO, UL_DEF_IO_VAL, UL_GN, UL_GN_VAL, UL_RT_PER_MLLN, UL_RT_PER_MLLN_CURR, UL_TRANS_DT,
                      UL_FF, MASTER_PLCY_NBR)
VALUES     ('-9999', '-9999', '-9999', '01/01/1900', '01/01/1900', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 
                      '01/01/1900', '01/01/1900', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '01/01/1900', 'Uncoded', 'Uncoded')
 END



------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].[UNDERLYING_LAYERS]
	

		/*Gather info for etl_controller*/
			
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

        SET @vs_user_message = 'Error: Loading table_name between '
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
	

