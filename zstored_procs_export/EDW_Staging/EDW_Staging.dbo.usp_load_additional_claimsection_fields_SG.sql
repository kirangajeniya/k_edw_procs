-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_claimsection_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_claimsection_fields_SG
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

        BEGIN TRANSACTION; 

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE'
        
		DELETE EDW_Staging.dbo.additional_claimsection_fields WHERE source_key = @source_key

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#TEMP') )
            DROP TABLE #TEMP;

        SELECT  DISTINCT
                A.CLM_CD ,
                A.SECT_CD ,
                A.STATTYPECODE ,
                A.STATVALCODE ,
                A.DESCRIPTIONOFLOSS1 ,
                A.DESCRIPTIONOFLOSS2 ,
                A.DESCRIPTIONOFLOSS3 ,
                A.SUMINSURED ,
                A.EXCESSAPPLICABLECURRENCY ,
                A.ECXESSAPPLICABLEORIGINALAMOUNT ,
                A.EXTERNALSURYEVORREF ,
                A.EXTSURYEVORESTCURRENCY ,
                A.EXTSURYEVORESTORIGINALAMOUNT ,
                A.INTERNALSURYEVORREF ,
                A.INTSURVEYORESTCURRENCY ,
                A.INTSURYEVORESTORIGINALAMOUNT ,
                A.REPAIRERREF ,
                A.REPAIRERESTIMATECURRENCY ,
                A.REPAIRERESTIMATEORIGINALAMOUNT
        INTO    #TEMP
        FROM    ( SELECT    CASE WHEN CLM120.loss2 = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-' + 'X'
                                 WHEN CLM120.claim IS NULL
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-' + 'X' + '-' + 'X' + '-' + 'X'
                                 ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                            END AS CLM_CD ,
                            CASE WHEN CLM120.loss2 = ' '
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-' + 'X' + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem)))
                                 WHEN CLM120.claim IS NULL
                                 THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-' + 'X' + '-' + 'X' + '-' + 'X'
                                      + '-' + 'X'
                                 ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                                      + '-'
                                      + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem)))
                            END AS SECT_CD ,
                            CLM120.styp20 AS STATTYPECODE ,
                            CLM120.sval20 AS STATVALCODE ,
                            CLM120.dloss1 AS DESCRIPTIONOFLOSS1 ,
                            CLM120.dloss2 AS DESCRIPTIONOFLOSS2 ,
                            CLM120.dloss3 AS DESCRIPTIONOFLOSS3 ,
                            CLM120.si AS SUMINSURED ,
                            CLM120.xscurr AS EXCESSAPPLICABLECURRENCY ,
                            CLM120.xsappl_ori AS ECXESSAPPLICABLEORIGINALAMOUNT ,
                            CLM120.extref AS EXTERNALSURYEVORREF ,
                            CLM120.extcur AS EXTSURYEVORESTCURRENCY ,
                            CLM120.extest_ori AS EXTSURYEVORESTORIGINALAMOUNT ,
                            CLM120.intref AS INTERNALSURYEVORREF ,
                            CLM120.intcur AS INTSURVEYORESTCURRENCY ,
                            CLM120.intest_ori AS INTSURYEVORESTORIGINALAMOUNT ,
                            CLM120.repref AS REPAIRERREF ,
                            CLM120.repcur AS REPAIRERESTIMATECURRENCY ,
                            CLM120.repest_ori AS REPAIRERESTIMATEORIGINALAMOUNT
                  FROM      AW_SRC.premium_singapore.clm100 CLM100
                             JOIN AW_SRC.premium_singapore.Clm120 CLM120 ON CLM100.claim = CLM120.claim
                            LEFT JOIN AW_SRC.premium_singapore.uwm100 P ON CLM100.policy = P.policy
                                                              AND CLM100.rencnt = P.rencnt
                                                              AND CLM100.endcnt = P.endcnt
                  WHERE     CONVERT(VARCHAR(50), LTRIM(RTRIM(CLM100.claim)))
                            + '-'
                            + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.clmant)))
                            + '-'
                            + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss)))
                            + '-'
                            + CONVERT(VARCHAR(10), LTRIM(RTRIM(CLM120.loss2)))
                            + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(clitem))) IS NOT NULL
                            AND P.branch = 'SB'
                ) A;


        INSERT  INTO EDW_Staging.dbo.additional_claimsection_fields
                ( CLM_CD ,
                  SECT_CD ,
                  GIASUBCLASS ,
                  HAZARDLEVEL ,
                  MAKEMODEL ,
                  OCCUPATION ,
                  TYPEOFVESSEL ,
                  DESCRIPTIONOFLOSS ,
                  TIMEBARMONTH ,
                  TIMEBARYEAR ,
                  YEWLIANSPARKSCHM ,
                  CARGONEWRENEWAL ,
                  NATURALCATASTROPHE ,
                  ATTACHMENTS ,
                  BACKCABINSEATING ,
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
                        CASE WHEN VW.StatTypeCode = 006
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 006
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 006
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 006
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 006
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 006
                             THEN VW5.StatValueShortDesc
                        END AS GIASUBCLASS ,
                        CASE WHEN VW.StatTypeCode = 007
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 007
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 007
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 007
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 007
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 007
                             THEN VW5.StatValueShortDesc
                        END AS HAZARDLEVEL ,
                        CASE WHEN VW.StatTypeCode = 009
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 009
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 009
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 009
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 009
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 009
                             THEN VW5.StatValueShortDesc
                        END AS MAKEMODEL ,
                        CASE WHEN VW.StatTypeCode = 011
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 011
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 011
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 011
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 011
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 011
                             THEN VW5.StatValueShortDesc
                        END AS OCCUPATION ,
                        CASE WHEN VW.StatTypeCode = 017
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 017
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 017
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 017
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 017
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 017
                             THEN VW5.StatValueShortDesc
                        END AS TYPEOFVESSEL ,
                        CASE WHEN VW.StatTypeCode = 021
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 021
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 021
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 021
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 021
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 021
                             THEN VW5.StatValueShortDesc
                        END AS DESCRIPTIONOFLOSS ,
                        CASE WHEN VW.StatTypeCode = 022
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 022
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 022
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 022
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 022
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 022
                             THEN VW5.StatValueShortDesc
                        END AS TIMEBARMONTH ,
                        CASE WHEN VW.StatTypeCode = 023
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 023
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 023
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 023
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 023
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 023
                             THEN VW5.StatValueShortDesc
                        END AS TIMEBARYEAR ,
                        CASE WHEN VW.StatTypeCode = 029
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 029
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 029
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 029
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 029
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 029
                             THEN VW5.StatValueShortDesc
                        END AS YEWLIANSPARKSCHM ,
                        CASE WHEN VW.StatTypeCode = 058
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 058
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 058
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 058
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 058
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 058
                             THEN VW5.StatValueShortDesc
                        END AS CARGONEWRENEWAL ,
                        CASE WHEN VW.StatTypeCode = 062
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 062
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 062
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 062
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 062
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 062
                             THEN VW5.StatValueShortDesc
                        END AS NATURALCATASTROPHE ,
                        CASE WHEN VW.StatTypeCode = 068
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 068
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 068
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 068
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 068
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 068
                             THEN VW5.StatValueShortDesc
                        END AS ATTACHMENTS ,
                        CASE WHEN VW.StatTypeCode = 069
                             THEN VW.StatValueShortDesc
                             WHEN VW1.StatTypeCode = 069
                             THEN VW1.StatValueShortDesc
                             WHEN VW2.StatTypeCode = 069
                             THEN VW2.StatValueShortDesc
                             WHEN VW3.StatTypeCode = 069
                             THEN VW3.StatValueShortDesc
                             WHEN VW4.StatTypeCode = 069
                             THEN VW4.StatValueShortDesc
                             WHEN VW5.StatTypeCode = 069
                             THEN VW5.StatValueShortDesc
                        END AS BACKCABINSEATING ,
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
                FROM    #TEMP T
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(T.STATTYPECODE,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              1, 4) = VW.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(T.STATTYPECODE,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              5, 4) = VW1.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(T.STATTYPECODE,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              9, 4) = VW2.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(T.STATTYPECODE,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              13, 4) = VW3.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(T.STATTYPECODE,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              17, 4) = VW4.StatValueCode
                        LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(T.STATTYPECODE,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(T.STATVALCODE,
                                                              21, 4) = VW5.StatValueCode;
				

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
