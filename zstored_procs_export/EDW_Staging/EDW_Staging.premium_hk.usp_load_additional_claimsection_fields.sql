-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_additional_claimsection_fields


CREATE PROCEDURE premium_hk.usp_load_additional_claimsection_fields
AS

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



		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
	
	        IF OBJECT_ID('tempdb.dbo.#clmsect_hk') IS NOT NULL
            DROP TABLE #clmsect_hk;

          SELECT   DISTINCT  CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2))),' '),'X') AS 
								   CLM_CD ,
								  CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clitem))) AS SECT_CD ,
                            cl.styp20 AS STATTYPECODE ,
                            cl.sval20 AS STATVALCODE,
                            cl.dloss1 AS DESCRIPTIONOFLOSS1 ,
                            cl.dloss2 AS DESCRIPTIONOFLOSS2 ,
                            cl.dloss3 AS DESCRIPTIONOFLOSS3 ,
                            cl.si AS SUMINSURED ,
                            cl.xscurr AS EXCESSAPPLICABLECURRENCY ,
                            cl.xsappl_ori AS ECXESSAPPLICABLEORIGINALAMOUNT ,
                            cl.extref AS EXTERNALSURYEVORREF ,
                            cl.extcur AS EXTSURYEVORESTCURRENCY ,
                            cl.extest_ori AS EXTSURYEVORESTORIGINALAMOUNT ,
                            cl.intref AS INTERNALSURYEVORREF ,
                            cl.intcur AS INTSURVEYORESTCURRENCY ,
                            cl.intest_ori AS INTSURYEVORESTORIGINALAMOUNT ,
                            cl.repref AS REPAIRERREF ,
                            cl.repcur AS REPAIRERESTIMATECURRENCY ,
                            cl.repest_ori AS REPAIRERESTIMATEORIGINALAMOUNT
				  INTO #clmsect_hk
                  FROM      AW_SRC.premium_hongkong.clm100_delta AS c
                            INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS cl  ON c.claim = cl.claim
                  WHERE    EXISTS (SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition AS pp WHERE pp.policy = c.policy AND pp.rencnt = c.rencnt)
				  AND c.archived = 0
				  AND cl.archived = 0;
				   


			
	   TRUNCATE TABLE EDW_Staging.premium_hk.additional_claimsection_fields;

        BEGIN TRANSACTION; 
			
 

		INSERT  INTO EDW_Staging.premium_hk.additional_claimsection_fields
                ( CLM_CD ,
                  SECT_CD ,
                  BUILDINGCONTENTCL ,
                  LARGECLAIM ,
                  CATASTROPHE ,
                  EXGRATIAPAYMENT ,
                  RESERVECURRENCY ,
                  FIREDECLARATION ,
                  HAZARDLEVELHK ,
                  ILLNESSACCIDENT ,
                  ALARMTYPE ,
                  ECCLASSIFICATION ,
                  DESCRIPTIONOFLOSS1 ,
                  DESCRIPTIONOFLOSS2 ,
                  DESCRIPTIONOFLOSS3 ,
                  SUMINSURED ,
                  EXCESSAPPLICABLECURRENCY ,
                  ECXESSAPPLICABLEORIGINALAMOUNT ,
                  EXTERNALSURYEVORREF ,
                  EXTSURYEVORESTCURRENCY ,
                  EXTSURYEVORESTORIGINALAMOUNT ,
                  INTERNALSURYEVORREF ,
                  INTSURVEYORESTCURRENCY ,
                  INTSURYEVORESTORIGINALAMOUNT ,
                  REPAIRERREF ,
                  REPAIRERESTIMATECURRENCY ,
                  REPAIRERESTIMATEORIGINALAMOUNT ,
				  source_key
                )
                SELECT  T.CLM_CD ,
                        T.SECT_CD ,
                        CASE WHEN VW.STATTYPECODE = 'BCL'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'BCL'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'BCL'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'BCL'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'BCL'
                             THEN VW4.STATVALUESHORTDESC
                        END AS BUILDINGCONTENTCL ,
                        CASE WHEN VW.STATTYPECODE = 'C001'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'C001'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'C001'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'C001'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'C001'
                             THEN VW4.STATVALUESHORTDESC
                        END AS LARGECLAIM ,
                        CASE WHEN VW.STATTYPECODE = 'C002'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'C002'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'C002'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'C002'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'C002'
                             THEN VW4.STATVALUESHORTDESC
                        END AS CATASTROPHE ,
                        CASE WHEN VW.STATTYPECODE = 'C003'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'C003'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'C003'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'C003'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'C003'
                             THEN VW4.STATVALUESHORTDESC
                        END AS EXGRATIAPAYMENT ,
                        CASE WHEN VW.STATTYPECODE = 'C007'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'C007'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'C007'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'C007'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'C007'
                             THEN VW4.STATVALUESHORTDESC
                        END AS RESERVECURRENCY ,
                        CASE WHEN VW.STATTYPECODE = 'F006'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'F006'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'F006'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'F006'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'F006'
                             THEN VW4.STATVALUESHORTDESC
                        END AS FIREDECLARATION ,
                        CASE WHEN VW.STATTYPECODE = 'HAZL'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'HAZL'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'HAZL'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'HAZL'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'HAZL'
                             THEN VW4.STATVALUESHORTDESC
                        END AS HAZARDLEVELHK ,
                        CASE WHEN VW.STATTYPECODE = 'M01'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'M01'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'M01'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'M01'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'M01'
                             THEN VW4.STATVALUESHORTDESC
                        END AS ILLNESSACCIDENT ,
                        CASE WHEN VW.STATTYPECODE = 'V001'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'V001'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'V001'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'V001'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'V001'
                             THEN VW4.STATVALUESHORTDESC
                        END AS ALARMTYPE ,
                        CASE WHEN VW.STATTYPECODE = 'W001'
                             THEN VW.STATVALUESHORTDESC
                             WHEN VW1.STATTYPECODE = 'W001'
                             THEN VW1.STATVALUESHORTDESC
                             WHEN VW2.STATTYPECODE = 'W001'
                             THEN VW2.STATVALUESHORTDESC
                             WHEN VW3.STATTYPECODE = 'W001'
                             THEN VW3.STATVALUESHORTDESC
                             WHEN VW4.STATTYPECODE = 'W001'
                             THEN VW4.STATVALUESHORTDESC
                        END AS ECCLASSIFICATION ,
                        T.DESCRIPTIONOFLOSS1 ,
                        T.DESCRIPTIONOFLOSS2 ,
                        T.DESCRIPTIONOFLOSS3 ,
                        T.SUMINSURED ,
                        T.EXCESSAPPLICABLECURRENCY ,
                        T.ECXESSAPPLICABLEORIGINALAMOUNT ,
                        T.EXTERNALSURYEVORREF ,
                        T.EXTSURYEVORESTCURRENCY ,
                        T.EXTSURYEVORESTORIGINALAMOUNT ,
                        T.INTERNALSURYEVORREF ,
                        T.INTSURVEYORESTCURRENCY ,
                        T.INTSURYEVORESTORIGINALAMOUNT ,
                        T.REPAIRERREF ,
                        T.REPAIRERESTIMATECURRENCY ,
                        T.REPAIRERESTIMATEORIGINALAMOUNT ,
						@source_key
                FROM    #clmsect_hk T
                        LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW ON SUBSTRING(T.STATTYPECODE,
                                                              1, 4) = VW.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              1, 4) = VW.STATVALUECODE
                        LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW1 ON SUBSTRING(T.STATTYPECODE,
                                                              5, 4) = VW1.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              5, 4) = VW1.STATVALUECODE
                        LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW2 ON SUBSTRING(T.STATTYPECODE,
                                                              9, 4) = VW2.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              9, 4) = VW2.STATVALUECODE
                        LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW3 ON SUBSTRING(T.STATTYPECODE,
                                                              13, 4) = VW3.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              13, 4) = VW3.STATVALUECODE
                        LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW4 ON SUBSTRING(T.STATTYPECODE,
                                                              17, 4) = VW4.STATTYPECODE
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              17, 4) = VW4.STATVALUECODE;
               				
        SET @vn_rows_processed = ROWCOUNT_BIG();

        
	
				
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

