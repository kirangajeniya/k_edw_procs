-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_additional_coverage_fields


CREATE PROCEDURE premium_hk.usp_load_additional_coverage_fields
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
	
	   IF  OBJECT_ID('tempdb.dbo.#current_endorsement')  IS NOT NULL
            DROP TABLE #current_endorsement;
			
       SELECT   DISTINCT   a.policy ,
				a.rencnt ,
				a.endcnt ,
				a.class,
				a.styp20 ,
                a.sval20,
				a.policyCodeType
		INTO    #current_endorsement
		FROM 
		(SELECT p.policy ,
				p.rencnt ,
				p.endcnt_latest AS endcnt ,
				bus_c.class,
				risk.styp20  AS styp20 ,
                risk.sval20 AS sval20,
				p.policyCodeType
				,RANK() OVER (PARTITION BY P.policy,P.rencnt,BUS_C.class ORDER BY bus_c.endcnt DESC,bus_c.lastmodified_date DESC,risk.itemno DESC,bus_c.riskno DESC, bus_c.riskgp DESC) AS rn
		
        FROM      EDW_Staging.premium_hk.policy_postacquisition AS p
                INNER JOIN AW_SRC.premium_hongkong.uwm120_delta AS bus_c ON 
                                                bus_c.policy = p.policy
                                                AND bus_c.rencnt = p.rencnt
                LEFT JOIN AW_SRC.premium_hongkong.uwm130_delta AS risk ON p.policy = risk.policy
                                              AND bus_c.endcnt = risk.endcnt
                                              AND p.rencnt = risk.rencnt
                                              AND bus_c.riskgp = risk.riskgp
                                              AND bus_c.riskno = risk.riskno
											  and risk.archived = 0
											  AND risk.policy != ''
            WHERE    ISNULL(bus_c.policy, '') != ''
					AND bus_c.archived = 0
					AND risk.styp20 IS NOT NULL
			) a WHERE a.rn =1;
         
		    
        CREATE INDEX CE_temp ON #current_endorsement (policy,rencnt,endcnt);

	   TRUNCATE TABLE EDW_Staging.premium_hk.additional_coverage_fields;

        BEGIN TRANSACTION; 
			
 

		 INSERT  INTO EDW_Staging.premium_hk.additional_coverage_fields
                ( POLICYCODE ,
                  SECTIONCODE ,
                  SECTIONDETAILCODE ,
                  COVERAGECODE ,
                  BUILDINGCONTENTCL ,
                  CATASTROPHE ,
                  FIREDECLARATION ,
                  BUSINESSSECTORS ,
                  HAZARDLEVELHK ,
                  ALARMTYPE ,
                  ECCLASSIFICATION ,
                  source_key
                )
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        BUILDINGCONTENTCL ,
                        CATASTROPHE ,
                        FIREDECLARATION ,
                        BUSINESSSECTORS ,
                        HAZARDLEVELHK ,
                        ALARMTYPE ,
                        ECCLASSIFICATION ,
						@source_key
                FROM    ( SELECT    p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ ISNULL(CAST(ce.class AS VARCHAR(5)), 0)+ '_'+ ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(ce.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageCode ,
                                    CASE WHEN VW.StatTypeCode = 'BCL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'BCL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'BCL'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUILDINGCONTENTCL ,
                                    CASE WHEN VW.StatTypeCode = 'C002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'C002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'C002'
                                         THEN VW2.StatValueShortDesc
                                    END AS CATASTROPHE ,
                                    CASE WHEN VW.StatTypeCode = 'F006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F006'
                                         THEN VW2.StatValueShortDesc
                                    END AS FIREDECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'HAZL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'HAZL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'HAZL'
                                         THEN VW2.StatValueShortDesc
                                    END AS HAZARDLEVELHK ,
                                    CASE WHEN VW.StatTypeCode = 'V001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'V001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'V001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ALARMTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ECCLASSIFICATION 
                         FROM   AW_SRC.Premium_hongkong.uwm100_delta AS p							
							     INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,ce.class,p.bs_cd,p.comdat) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = ce.class --AND lob.archived = 0
									LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(ce.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(ce.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(ce.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              9, 4) = VW2.StatValueCode
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE   p.archived = 0

                UNION ALL

						/*Facultative RI Policy Code*/
                SELECT  DISTINCT
                                   'RI_' + p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    'RI_' +p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ ISNULL(CAST(ce.class AS VARCHAR(5)), 0)+ '_'+ ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                                    'RI_'+p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(ce.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageCode ,
                                    CASE WHEN VW.StatTypeCode = 'BCL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'BCL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'BCL'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUILDINGCONTENTCL ,
                                    CASE WHEN VW.StatTypeCode = 'C002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'C002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'C002'
                                         THEN VW2.StatValueShortDesc
                                    END AS CATASTROPHE ,
                                    CASE WHEN VW.StatTypeCode = 'F006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F006'
                                         THEN VW2.StatValueShortDesc
                                    END AS FIREDECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'HAZL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'HAZL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'HAZL'
                                         THEN VW2.StatValueShortDesc
                                    END AS HAZARDLEVELHK ,
                                    CASE WHEN VW.StatTypeCode = 'V001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'V001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'V001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ALARMTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ECCLASSIFICATION 
                           FROM   AW_SRC.Premium_hongkong.uwm100_delta AS p							
							     INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,ce.class,p.bs_cd,p.comdat) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = ce.class --AND lob.archived = 0
									LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(ce.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(ce.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(ce.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(ce.sval20,
                                                              9, 4) = VW2.StatValueCode
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE    p.archived = 0
						  AND ce.PolicyCodeType = 'FNP'
                 UNION ALL

						/*Treaty RI Policy Code*/
                SELECT  DISTINCT
                         'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                                    'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001001' AS CoverageCode ,
                                    NULL AS BUILDINGCONTENTCL ,
                                    NULL AS CATASTROPHE ,
                                    NULL AS FIREDECLARATION ,
                                    NULL AS BUSINESSSECTORS ,
                                    NULL AS HAZARDLEVELHK ,
                                    NULL AS ALARMTYPE ,
                                    NULL AS ECCLASSIFICATION 
                         FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 					LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta  AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
								LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
							WHERE tty.source_key = @source_key

				) AS a
                
           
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

