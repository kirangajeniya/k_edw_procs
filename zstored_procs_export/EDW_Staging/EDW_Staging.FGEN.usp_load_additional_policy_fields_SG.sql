-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_additional_policy_fields_SG


CREATE PROCEDURE FGEN.usp_load_additional_policy_fields_SG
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

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
        
        DELETE  EDW_Staging.FGEN.additional_policy_fields
        WHERE   source_key = @source_key; 

	 ;
        WITH    cte_policy_rnk
                  AS ( SELECT   * ,
                                RANK() OVER ( PARTITION BY IUWP2_POL_NO ORDER BY IUWP2_ITEM_NO
						, IUWP2_SECT_NO
						, IUWP2_POL_ENDT_NO DESC ) AS end_rnk
                       FROM     AW_SRC.FGEN_SG.IUMPL2TR WITH ( NOLOCK )
                     ),

                cte_xml_insured_details
                  AS ( SELECT DISTINCT
                                IUWP2_POL_NO AS policycode ,
                                ( SELECT    CASE WHEN prim_detl.IUWP2_TR_GENDER_CD = 'M'
                                                 THEN 'Mr'
                                                 WHEN prim_detl.IUWP2_TR_GENDER_CD = 'F'
                                                      AND prim_detl.IUWP2_TR_MARITAL_STAT_CD = 'S'
                                                 THEN 'Miss'
                                                 WHEN prim_detl.IUWP2_TR_GENDER_CD = 'F'
                                                      AND prim_detl.IUWP2_TR_MARITAL_STAT_CD <> 'S'
                                                 THEN 'Mrs'
                                                 ELSE 'Uncoded'
                                            END AS primary_insured_title ,
                                            CASE WHEN prim_detl.IUWP2_TR_TRV_NAME = ''
                                                      OR prim_detl.IUWP2_TR_TRV_NAME IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE prim_detl.IUWP2_TR_TRV_NAME
                                            END AS primary_insured_name ,
                                            'Uncoded' AS primary_insured_id_type ,
                                            CASE WHEN prim_detl.IUWP2_TR_PASS_NO = ''
                                                      OR prim_detl.IUWP2_TR_PASS_NO IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE prim_detl.IUWP2_TR_PASS_NO
                                            END AS primary_insured_id_no ,
                                            CASE WHEN CONVERT(VARCHAR(100), prim_detl.IUWP2_TR_DOB) = ''
                                                      OR CONVERT(VARCHAR(100), prim_detl.IUWP2_TR_DOB) IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE CONVERT(VARCHAR(100), prim_detl.IUWP2_TR_DOB)
                                            END AS primary_insured_dob
                                  FROM      cte_policy_rnk AS prim_detl
                                  WHERE     prim_detl.IUWP2_POL_NO = pol_detl.IUWP2_POL_NO
                                            AND prim_detl.end_rnk = 1
                                            AND prim_detl.IUWP2_TR_SEQ_NO = 1 /*Santosh Joshi - 26/06/2017 - seq 1 is primary insured*/
                                FOR
                                  XML PATH('primary_insured_details')
                                ) AS primary_insured_details ,
                                ( SELECT    CASE WHEN add_detl.IUWP2_TR_GENDER_CD = 'M'
                                                 THEN 'Mr'
                                                 WHEN add_detl.IUWP2_TR_GENDER_CD = 'F'
                                                      AND add_detl.IUWP2_TR_MARITAL_STAT_CD = 'S'
                                                 THEN 'Miss'
                                                 WHEN add_detl.IUWP2_TR_GENDER_CD = 'F'
                                                      AND add_detl.IUWP2_TR_MARITAL_STAT_CD <> 'S'
                                                 THEN 'Mrs'
                                                 ELSE 'Uncoded'
                                            END AS additional_insured_title ,
                                            CASE WHEN add_detl.IUWP2_TR_TRV_NAME = ''
                                                      OR add_detl.IUWP2_TR_TRV_NAME IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE add_detl.IUWP2_TR_TRV_NAME
                                            END AS additional_insured_name ,
                                            'Uncoded' AS additional_insured_id_type ,
                                            CASE WHEN add_detl.IUWP2_TR_PASS_NO = ''
                                                      OR add_detl.IUWP2_TR_PASS_NO IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE add_detl.IUWP2_TR_PASS_NO
                                            END AS additional_insured_id_no ,
                                            CASE WHEN CONVERT(VARCHAR(100), add_detl.IUWP2_TR_DOB) = ''
                                                      OR CONVERT(VARCHAR(100), add_detl.IUWP2_TR_DOB) IS NULL
                                                 THEN 'Uncoded'
                                                 ELSE CONVERT(VARCHAR(100), add_detl.IUWP2_TR_DOB)
                                            END AS additional_insured_dob
                                  FROM      cte_policy_rnk AS add_detl
                                  WHERE     add_detl.IUWP2_POL_NO = pol_detl.IUWP2_POL_NO
                                            AND add_detl.end_rnk = 1
                                            AND add_detl.IUWP2_TR_SEQ_NO <> 1 /*Santosh Joshi - 26/06/2017 - seq >1 are additional insured*/
                                FOR
                                  XML PATH('additional_insured_details')
                                ) AS additional_insured_details
                       FROM     cte_policy_rnk AS pol_detl
                     ),

                cte_clause
                  AS ( SELECT   c1.POLICYNO AS policycode ,
                                c1.ENDTNO AS endorsement_num ,
                                ( SELECT    CLAUSECODE + ', '
                                  FROM      AW_SRC.FGEN_SG.IUMPOLTERM c2
                                  WHERE     c2.POLICYNO = c1.POLICYNO
                                            AND c1.ENDTNO = c2.ENDTNO
                                FOR
                                  XML PATH('')
                                ) AS clause_code
                       FROM     AW_SRC.FGEN_SG.IUMPOLTERM AS c1 WITH ( NOLOCK )
                       GROUP BY c1.POLICYNO ,
                                c1.ENDTNO
                     )

            INSERT  INTO FGEN.additional_policy_fields
                    ( policy_code ,
                      trip_type ,
                      policy_holder_title ,
                      policy_created_time ,
                      policy_holder_dob ,
                      policy_holder_email_address_1 ,
                      policy_holder_email_address_2 ,
                      policy_holder_home_phone ,
                      policy_holder_office_phone ,
                      nric_number ,
                      passport_number ,
                      method_of_pay ,
                      primary_insured_details ,
                      additional_insured_details ,
                      adults_count ,
                      children_count ,
                      promotion_code ,
                      clause_code ,
                      distribution_channel ,
                      booked_date ,
					  portal_flag,
                      source_key
			        )
                    SELECT  policy_code ,
                            trip_type ,
                            policy_holder_title ,
                            policy_created_time ,
                            policy_holder_dob ,
                            policy_holder_email_address_1 ,
                            policy_holder_email_address_2 ,
                            policy_holder_home_phone ,
                            policy_holder_office_phone ,
                            nric_number ,
                            passport_number ,
                            method_of_pay ,
                            primary_insured_details ,
                            additional_insured_details ,
                            adults_count ,
                            children_count ,
                            promotion_code ,
                            clause_code ,
                            distribution_channel ,
                            booked_date ,
							portal_flag,
                            @source_key
                    FROM    ( SELECT    IUWP1_POL_NO AS policy_code ,
                                        CASE WHEN LTRIM(RTRIM(term.IAXMC_CD_DC)) = ''
                                                  OR term.IAXMC_CD_DC IS NULL
                                             THEN 'Uncoded'
                                             ELSE term.IAXMC_CD_DC
                                        END AS trip_type ,
                                        CASE WHEN LTRIM(RTRIM(c1.IUWPC_PREFIX2)) = ''
                                                  OR c1.IUWPC_PREFIX2 IS NULL
                                             THEN 'Uncoded'
                                             ELSE c1.IUWPC_PREFIX2
                                        END AS policy_holder_title ,
                                        RIGHT('00'
                                              + CONVERT(VARCHAR(2), ( p.IUWP1_ENTRY_TM
                                                              / 10000 ) % 100),
                                              2) + ':' + RIGHT('00'
                                                              + CONVERT(VARCHAR(2), ( p.IUWP1_ENTRY_TM
                                                              / 100 ) % 100),
                                                              2) + ':'
                                        + RIGHT('00'
                                                + CONVERT(VARCHAR(2), ( p.IUWP1_ENTRY_TM
                                                              / 1 ) % 100), 2) AS policy_created_time ,
										FGEN.convert_to_date(ISNULL(c1.IUWPC_DOB,0))  AS policy_holder_dob,
                                        CASE WHEN LTRIM(RTRIM(c1.IUWPC_CLI_EMAIL1)) = ''
                                                  OR c1.IUWPC_CLI_EMAIL1 IS NULL
                                             THEN 'Uncoded'
                                             ELSE c1.IUWPC_CLI_EMAIL1
                                        END AS policy_holder_email_address_1 ,
                                        CASE WHEN LTRIM(RTRIM(c1.IUWPC_CLI_EMAIL2)) = ''
                                                  OR c1.IUWPC_CLI_EMAIL2 IS NULL
                                             THEN 'Uncoded'
                                             ELSE c1.IUWPC_CLI_EMAIL2
                                        END AS policy_holder_email_address_2 ,
                                        CASE WHEN LTRIM(RTRIM(c1.IUWPC_HM_PHONE)) = ''
                                                  OR c1.IUWPC_HM_PHONE IS NULL
                                             THEN 'Uncoded'
                                             ELSE c1.IUWPC_HM_PHONE
                                        END AS policy_holder_home_phone ,
                                        CASE WHEN LTRIM(RTRIM(c1.IUWPC_OFF_PHONE)) = ''
                                                  OR c1.IUWPC_OFF_PHONE IS NULL
                                             THEN 'Uncoded'
                                             ELSE c1.IUWPC_OFF_PHONE
                                        END AS policy_holder_office_phone ,
                                        CASE WHEN LTRIM(RTRIM(c2.IUWPC_NRIC_NO)) = ''
                                                  OR c2.IUWPC_NRIC_NO IS NULL
                                             THEN 'Uncoded'
                                             ELSE c2.IUWPC_NRIC_NO
                                        END AS nric_number ,
                                        CASE WHEN LTRIM(RTRIM(c2.IUWPC_PASSPORT_NO)) = ''
                                                  OR c2.IUWPC_PASSPORT_NO IS NULL
                                             THEN 'Uncoded'
                                             ELSE c2.IUWPC_PASSPORT_NO
                                        END AS passport_number ,
                                        CASE WHEN LTRIM(RTRIM(p.IUWP1_METH_PAY)) = ''
                                                  OR p.IUWP1_METH_PAY IS NULL
                                             THEN 'Uncoded'
                                             ELSE p.IUWP1_METH_PAY
                                        END AS method_of_pay ,
                                        cte.primary_insured_details ,
                                        CASE WHEN cte.primary_insured_details = cte.additional_insured_details
                                             THEN NULL
                                             ELSE cte.additional_insured_details
                                        END AS additional_insured_details 
										,p.IUWP1_ADULT_MEM_CNT AS adults_count
										,p.IUWP1_CHILD_MEM_CNT AS children_count
                                        ,CASE WHEN LTRIM(RTRIM(p.IUWP1_CAMP_CD)) = ''
                                                  OR p.IUWP1_CAMP_CD IS NULL
                                             THEN 'Uncoded'
                                             ELSE p.IUWP1_CAMP_CD
                                        END AS promotion_code ,
                                        ISNULL(LEFT(cl.clause_code,
                                                    LEN(cl.clause_code) - 1),
                                               'Uncoded') AS clause_code ,
                                        CASE	WHEN	(h.SERV_AGENT = 'DIR' AND CHARINDEX('ICR',brk.role)>0)
												THEN	'AFFINITY'	ELSE	c.GD8 END AS distribution_channel ,                                        
										FGEN.convert_to_date(ISNULL(p.IUWP1_ACC_DT,0)) AS booked_date,
										pc.IAXMC_CD_DC AS portal_flag,
                                        RANK() OVER ( PARTITION BY p.IUWP1_POL_NO ORDER BY p.IUWP1_POL_ENDT_NO DESC ) AS latest_end
                              FROM      AW_SRC.FGEN_SG.IUMPL1A p
										LEFT JOIN AW_SRC.FGEN_SG.PARTY brk ON brk.PARTYID = p.IUWP1_ACC_CD
                                        LEFT JOIN AW_SRC.FGEN_SG.PARTY_INTRM_HIST
                                        AS h ON p.IUWP1_ACC_CD = h.PARTYID
                                                AND h.SCN = ( SELECT
                                                              MAX(SCN)
                                                              FROM
                                                              AW_SRC.FGEN_SG.PARTY_INTRM_HIST i
                                                              WHERE
                                                              i.PARTYID = h.PARTYID
                                                            )
                                        LEFT JOIN DM_DataStandard.fgen.GD8Map
                                        AS c ON h.SERV_AGENT = c.FGEN_DistributionChannelCode
                                                AND c.source_key = @source_key
                                        LEFT JOIN AW_SRC.FGEN_SG.IUWCLIN AS c1 ON c1.IUWPC_POL_NO = p.IUWP1_POL_NO
                                                              AND c1.IUWPC_POL_ENDT_NO = p.IUWP1_POL_ENDT_NO
                                        LEFT JOIN AW_SRC.FGEN_SG.IUWCLIN_SG AS c2 ON c2.IUWPC_POL_NO = p.IUWP1_POL_NO
                                                              AND c2.IUWPC_POL_ENDT_NO = p.IUWP1_POL_ENDT_NO
                                        LEFT JOIN AW_SRC.FGEN_SG.IAXMMCCD AS term ON term.IAXMC_CD = p.IUWP1_TERM
                                                              AND term.IAXMC_TP = 'TERM'
                                        LEFT JOIN cte_xml_insured_details AS cte ON cte.policycode = p.IUWP1_POL_NO
                                        LEFT JOIN cte_clause AS cl ON cl.policycode = p.IUWP1_POL_NO
                                                              AND cl.endorsement_num = p.IUWP1_POL_ENDT_NO
										LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD AS pc WITH (NOLOCK) ON p.SOURCE = pc.IAXMC_CD AND pc.IAXMC_TP = 'TRSR'
                              WHERE     1 = 1
                            ) ap
                    WHERE   ap.latest_end = 1;			
				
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
