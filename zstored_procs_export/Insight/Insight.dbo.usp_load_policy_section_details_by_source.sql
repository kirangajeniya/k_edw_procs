-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_policy_section_details_by_source


CREATE PROCEDURE [dbo].[usp_load_policy_section_details_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS
 /*****************************************************************************
	**		Name:	dbo.usp_load_policy_section_details_by_source
	**		Desc:	This proc loads data from Insight.mapping.policy_section_details into
	**          INSIGHT.dbo.policy_section_details.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?         	?                  Initial version.
  **    03/05/2015  Robert Mc Gonigle  Added proc end time timestamp.
  **                                   AccuRev 1309, INC0192800, CCB #4878.
	******************************************************************************/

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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT ,
        @v_source_key INT

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT

    IF ( @v_work_to_do = 1 )
        BEGIN
	

            BEGIN TRY 

                BEGIN TRANSACTION 		
				
                DECLARE @vn_max_key INT ,
                    @vn_source_key INT 

                SELECT  @vn_source_key = source_key
                FROM    INSIGHT..sources
                WHERE   source_name = @ps_source_name;

                SELECT  @vn_max_key = ISNULL(MAX(policy_key), 0)
                FROM    dbo.policies;
				
                DECLARE @rowcounts TABLE
                    (
                      mergeAction NVARCHAR(10)
                    );

                DECLARE @insertCount INT ,
                    @updateCount INT ,
                    @deleteCount INT;

                -- START MERGE
                MERGE dbo.policy_section_details AS dest
                USING
                    ( SELECT    policy_section_detail_mapping_key ,
                                policy_section_detail_key ,
                                psd.source_key ,
                                written_line_percentage ,
                                actual_signed_line_percentage ,
                                broker_order_percentage ,
                                deduction_percentage ,
                                signed_order_percentage ,
                                estimated_signed_line_percentage ,
                                total_premium_100 ,
                                section_premium ,
                                section_premium_USD ,
                                section_premium_exchange_rate ,
                                ISNULL(department_key, -4) AS department_key ,
                                ISNULL(geo_country_key, -4) AS geo_country_key ,
                                ISNULL(iso_currency_key, -4) AS iso_currency_key ,
                                ISNULL(PUC_key, -4) AS PUC_key ,
                                ISNULL(product_key, -4) AS product_key ,
                                ISNULL(line_of_business_key, -4) AS line_of_business_key ,
                                ISNULL(risk_code_key, -4) AS risk_code_key ,
                                ISNULL(psd.department_mapping_key, -4) AS department_mapping_key ,
                                ISNULL(psd.PUC_mapping_key, -4) AS PUC_mapping_key ,
                                ISNULL(psd.product_mapping_key, -4) AS product_mapping_key ,
                                ISNULL(psd.line_of_business_mapping_key, -4) AS line_of_business_mapping_key ,
                                ISNULL(psd.risk_code_mapping_key, -4) AS risk_code_mapping_key ,
                                risk_split_percentage ,
                                policy_key ,
                                policy_key AS policy_mapping_key , -- get this
                                policy_section_key ,
                                policy_section_detail_reference ,
                                policy_section_detail_name ,
                                policy_section_mapping_key ,
                                broker_order_percentage AS brokerage_percentage ,
                                class_of_business_mapping_key ,
                                ISNULL(severity_code_key, -4) AS severity_code_key ,
                                ISNULL(sc.severity_code_mapping_key, -4) AS severity_code_mapping_key ,
                                ISNULL(reserve_qualifier_key, -4) AS reserve_qualifier_key ,
                                ISNULL(rq.reserve_qualifier_mapping_key, -4) AS reserve_qualifier_mapping_key ,
                                start_day_key ,
                                end_day_key ,
                                etl.dbo.get_sql_date(start_day_key) AS start_datetime ,
                                ISNULL(etl.dbo.get_sql_date(end_day_key), CONVERT(datetime, '9999-12-31 23:59:59.997'))  AS end_datetime
                      FROM      mapping.policy_section_details psd
                                LEFT JOIN mapping.departments dep ON psd.department_mapping_key = dep.department_mapping_key
                                LEFT JOIN mapping.line_of_business lob ON psd.line_of_business_mapping_key = lob.line_of_business_mapping_key
                                LEFT JOIN mapping.PUCs puc ON psd.PUC_mapping_key = puc.PUC_mapping_key
                                LEFT JOIN mapping.products pro ON psd.product_mapping_key = pro.product_mapping_key
                                LEFT JOIN mapping.risk_codes rc ON psd.risk_code_mapping_key = rc.risk_code_mapping_key
                                LEFT JOIN mapping.geo_locations gl ON psd.geo_location_mapping_key = gl.geo_location_mapping_key
                                LEFT JOIN mapping.currencies c ON psd.currency_mapping_key = c.currency_mapping_key
                                LEFT JOIN mapping.reserve_qualifiers rq ON rq.reserve_qualifier_mapping_key = psd.reserve_qualifier_mapping_key
                                LEFT JOIN mapping.severity_codes sc ON sc.severity_code_mapping_key = psd.severity_code_mapping_key
                      WHERE		psd.source_key = @vn_source_key
                    ) AS src
                ON dest.policy_section_detail_mapping_key = src.policy_section_detail_mapping_key
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT ( policy_section_detail_mapping_key ,
                             policy_section_detail_key ,
                             source_key ,
                             written_line_percentage ,
                             actual_signed_line_percentage ,
                             broker_order_percentage ,
                             deduction_percentage ,
                             signed_order_percentage ,
                             estimated_signed_line_percentage ,
                             total_premium_100 ,
                             section_premium ,
                             section_premium_USD ,
                             section_premium_exchange_rate ,
                             department_key ,
                             geo_country_key ,
                             iso_currency_key ,
                             line_of_business_key ,
                             PUC_key ,
                             product_key ,
                             risk_code_key ,
                             risk_split_percentage ,
                             policy_section_mapping_key ,
                             department_mapping_key ,
                             line_of_business_mapping_key ,
                             PUC_mapping_key ,
                             product_mapping_key ,
                             risk_code_mapping_key ,
                             brokerage_percentage ,
                             class_of_business_mapping_key ,
                             severity_code_key ,
                             severity_code_mapping_key ,
                             reserve_qualifier_key ,
                             reserve_qualifier_mapping_key ,
                             start_day_key ,
                             end_day_key ,
                             start_datetime ,
                             end_datetime ,
                             policy_section_key ,
                             policy_key ,
                             policy_mapping_key

									
                           )
                    VALUES ( src.policy_section_detail_mapping_key ,
                             src.policy_section_detail_key ,
                             src.source_key ,
                             src.written_line_percentage ,
                             src.actual_signed_line_percentage ,
                             src.broker_order_percentage ,
                             src.deduction_percentage ,
                             src.signed_order_percentage ,
                             src.estimated_signed_line_percentage ,
                             src.total_premium_100 ,
                             src.section_premium ,
                             src.section_premium_USD ,
                             src.section_premium_exchange_rate ,
                             src.department_key ,
                             src.geo_country_key ,
                             src.iso_currency_key ,
                             src.line_of_business_key ,
                             src.PUC_key ,
                             src.product_key ,
                             src.risk_code_key ,
                             src.department_mapping_key ,
                             src.line_of_business_mapping_key ,
                             src.PUC_mapping_key ,
                             src.product_mapping_key ,
                             src.risk_code_mapping_key ,
                             src.risk_split_percentage ,
                             src.policy_section_mapping_key ,
                             src.brokerage_percentage ,
                             src.class_of_business_mapping_key ,
                             src.severity_code_key ,
                             src.severity_code_mapping_key ,
                             src.reserve_qualifier_key ,
                             src.reserve_qualifier_mapping_key ,
                             src.start_day_key ,
                             src.end_day_key ,
                             src.start_datetime ,
                             ISNULL(src.end_datetime, CONVERT(datetime, '9999-12-31 23:59:59.997')) ,
                             src.policy_section_key ,
                             src.policy_key ,
                             src.policy_mapping_key

									
                           )
                WHEN MATCHED THEN
                    UPDATE SET policy_section_detail_mapping_key = src.policy_section_detail_mapping_key ,
                              policy_section_detail_key = src.policy_section_detail_key ,
                              source_key = src.source_key ,
                              written_line_percentage = src.written_line_percentage ,
                              actual_signed_line_percentage = src.actual_signed_line_percentage ,
                              broker_order_percentage = src.broker_order_percentage ,
                              deduction_percentage = src.deduction_percentage ,
                              signed_order_percentage = src.signed_order_percentage ,
                              estimated_signed_line_percentage = src.estimated_signed_line_percentage ,
                              total_premium_100 = src.total_premium_100 ,
                              section_premium = src.section_premium ,
                              section_premium_USD = src.section_premium_USD ,
                              section_premium_exchange_rate = src.section_premium_exchange_rate ,
                              department_key = src.department_key ,
                              geo_country_key = src.geo_country_key ,
                              iso_currency_key = src.iso_currency_key ,
                              line_of_business_key = src.line_of_business_key ,
                              PUC_key = src.PUC_key ,
                              product_key = src.product_key ,
                              risk_code_key = src.risk_code_key ,
                              department_mapping_key = src.department_mapping_key ,
                              line_of_business_mapping_key = src.line_of_business_mapping_key ,
                              PUC_mapping_key = src.PUC_mapping_key ,
                              product_mapping_key = src.product_mapping_key ,
                              risk_code_mapping_key = src.risk_code_mapping_key ,
                              risk_split_percentage = src.risk_split_percentage ,
                              policy_section_mapping_key = src.policy_section_mapping_key ,
                              brokerage_percentage = src.brokerage_percentage ,
                              class_of_business_mapping_key = src.class_of_business_mapping_key ,
                              severity_code_mapping_key = src.severity_code_mapping_key ,
                              reserve_qualifier_mapping_key = src.reserve_qualifier_mapping_key ,
                              start_day_key = src.start_day_key ,
                              end_day_key = src.end_day_key ,
                              start_datetime = src.start_datetime ,
                              end_datetime = ISNULL(src.end_datetime, CONVERT(datetime, '9999-12-31 23:59:59.997')) ,
                              policy_section_key = src.policy_section_key ,
                              policy_key = src.policy_key ,
                              policy_mapping_key = src.policy_mapping_key
                WHEN NOT MATCHED BY SOURCE THEN
                    DELETE
                OUTPUT
                    $action
                    INTO @rowcounts;

                SELECT  @insertcount = [INSERT] ,
                        @updatecount = [UPDATE] ,
                        @deletecount = [DELETE]
                FROM    ( SELECT    mergeAction ,
                                    1 rows
                          FROM      @rowcounts
                        ) p PIVOT
				( COUNT(rows) FOR mergeAction IN ( [INSERT], [UPDATE],
                                                   [DELETE] ) ) as pvt;       
				-- END MERGE
										
		/*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = @insertcount + @updatecount
                        + @deletecount                                                

                SET @v_process_end_datetime = CURRENT_TIMESTAMP
                
		/*Update etl_controller:*/
                       
                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name										
							

                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading dbo.policies between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name	
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
                EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                    @ps_group_name = NULL, @ps_batch_group_name = NULL,
                    @ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END
	

