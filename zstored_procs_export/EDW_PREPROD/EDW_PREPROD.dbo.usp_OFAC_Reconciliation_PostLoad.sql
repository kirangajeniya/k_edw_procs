-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_OFAC_Reconciliation_PostLoad

--------------------------------------------------------------------------------
-- Stored Procedure: usp_OFAC_Reconciliation_PostLoad
--------------------------------------------------------------------------------
-- 2022-08-30 ststeedman SD-198186 Q2 2022 Compliance Link Reconciliation
--------------------------------------------------------------------------------
-- 2022-08-30 ststeedman Rows: 4,723,704 Runtime: 00:03:11
--------------------------------------------------------------------------------
CREATE PROCEDURE dbo.usp_OFAC_Reconciliation_PostLoad AS
BEGIN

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
          @vs_object_name VARCHAR(50)

  SET @vn_error = 0
  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
          + OBJECT_NAME(@@PROCID)
  SET @vn_rows_processed = 0
  SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

  BEGIN TRY 

    BEGIN TRANSACTION

        --------------------------------------------------------------------------------
        -- One Comma
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 6601
        --------------------------------------------------------------------------------
        -- select [Filename], [Case Id], [Dataset Name ], [Match Id],
        update EDW_PREPROD.dbo.OFAC_Reconciliation_All set 
          [Unique Customer ID] = [Unique Customer ID] + ',' + [Assigned User]
        , [Assigned User] = [Sub-case ID]
        , [Sub-case ID] = [Sub-case Status]
        , [Sub-case Status] = [Input Record Status ]
        , [Input Record Status ] = [Screening Expiration Date]
        , [Screening Expiration Date] = [Match Status]
        , [Match Status] = [Match Type]
        , [Match Type] = [Last Updated By]
        , [Last Updated By] = [Last Updated Date]
        , [Last Updated Date] = [Risk Score]
        , [Risk Score] = [Entity Id]
        , [Entity Id] = [Initial Input Record Version]
        , [Initial Input Record Version] = [Current Input Record Version]
        , [Current Input Record Version] = [Record Sample]
        , [Record Sample]                = NULL
        , [Stop Descriptor]              = NULL
        , [Entity Text]                  = NULL
        from EDW_PREPROD.dbo.OFAC_Reconciliation_All
        where [Unique Customer Id] not like '%"'
        and [Assigned user] like '%"'; -- Terminating "

        --------------------------------------------------------------------------------
        -- Two Commas
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 344
        --------------------------------------------------------------------------------
        -- select [Filename], [Case Id], [Dataset Name ], [Match Id],
        update EDW_PREPROD.dbo.OFAC_Reconciliation_All set 
          [Unique Customer ID] = [Unique Customer ID] + ',' + [Assigned User] + ',' + [Sub-case ID]
        , [Assigned User] = [Sub-case Status]
        , [Sub-case ID] = [Input Record Status ]
        , [Sub-case Status] = [Screening Expiration Date]
        , [Input Record Status ] = [Match Status]
        , [Screening Expiration Date] = [Match Type]
        , [Match Status] = [Last Updated By]
        , [Match Type] = [Last Updated Date]
        , [Last Updated By] = [Risk Score]
        , [Last Updated Date] = [Entity Id]
        , [Risk Score] = [Initial Input Record Version]
        , [Entity Id] = [Current Input Record Version]
        , [Initial Input Record Version] = [Record Sample]
        , [Current Input Record Version] = [Stop Descriptor]
        , [Record Sample]                = NULL
        , [Stop Descriptor]              = NULL
        , [Entity Text]                  = NULL
        from EDW_PREPROD.dbo.OFAC_Reconciliation_All
        where [Unique Customer Id] not like '%"'
        and [Assigned user] not like '%"'
        and [sub-case id] like '%"'; -- Terminating "

        --------------------------------------------------------------------------------
        -- -- Three Commas 
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 14 
        -- "82837788","82837788","82837788","82837788","82837788","51366748","51303715",
        -- "51241879","66042081","51174452","51428448","51428448","51428450","51428449")
        --------------------------------------------------------------------------------
        -- select [Filename], [Case Id], [Dataset Name ], [Match Id],
        update EDW_PREPROD.dbo.OFAC_Reconciliation_All set 
          [Unique Customer ID] = [Unique Customer ID] + ',' + [Assigned User] + ',' + [Sub-case ID] + ',' + [Sub-case Status] 
        , [Assigned User] = [Input Record Status ]
        , [Sub-case ID] = [Screening Expiration Date]
        , [Sub-case Status] = [Match Status]
        , [Input Record Status ] = [Match Type]
        , [Screening Expiration Date] = [Last Updated By]
        , [Match Status] = [Last Updated Date]
        , [Match Type] = [Risk Score]
        , [Last Updated By] = [Entity Id]
        , [Last Updated Date] = [Initial Input Record Version]
        , [Risk Score] = [Current Input Record Version]
        , [Entity Id] = [Record Sample]
        , [Initial Input Record Version] = [Stop Descriptor]
        , [Current Input Record Version] = SUBSTRING([Entity Text], 0, CHARINDEX(',', [Entity Text]))
        , [Record Sample]                = NULL
        , [Stop Descriptor]              = NULL
        , [Entity Text]                  = NULL
        from EDW_PREPROD.dbo.OFAC_Reconciliation_All
        where [Unique Customer Id] not like '%"'
        and [Assigned user] not like '%"'
        and [sub-case id] not like '%"'
        and [sub-case status] like '%"'; -- Terminating "

        --------------------------------------------------------------------------------
        -- Four Commas
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 0
        --------------------------------------------------------------------------------
        -- select [Filename], [Case Id], [Dataset Name ], [Match Id],
        -- update EDW_PREPROD.dbo.OFAC_Reconciliation_All set 
        --   [Unique Customer ID] = [Unique Customer ID] + ',' + [Assigned User] + ',' + [Sub-case ID] + ',' + [Sub-case Status] + ',' + [Input Record Status ]
        -- , [Assigned User] = [Screening Expiration Date]
        -- , [Sub-case ID] = [Match Status]
        -- , [Sub-case Status] = [Match Type]
        -- , [Input Record Status ] = [Last Updated By]
        -- , [Screening Expiration Date] = [Last Updated Date]
        -- , [Match Status] = [Risk Score]
        -- , [Match Type] = [Entity Id]
        -- , [Last Updated By] = [Initial Input Record Version]
        -- , [Last Updated Date] = [Current Input Record Version]
        -- , [Risk Score] = [Record Sample]
        -- , [Entity Id] = [Stop Descriptor]
        -- , [Entity Id]                    = SUBSTRING([Entity Text], 0, CHARINDEX(',', [Entity Text]))
        -- , [Initial Input Record Version] = LEFT(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text]) + 1, LEN([Entity Text])),CHARINDEX(',', SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text]) + 1, LEN([Entity Text]))) - 1)
        -- , [Current Input Record Version] = LEFT(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1, LEN([Entity Text])), CHARINDEX(',', SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1, LEN([Entity Text]))) - 1)
        -- , [Record Sample]                = NULL --REVERSE(SUBSTRING(REVERSE(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1) + 1, LEN([Entity Text]))), CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1, LEN([Entity Text])))
        -- , [Stop Descriptor]              = NULL --REVERSE(LEFT(SUBSTRING(REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1, CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1), CHARINDEX(',', SUBSTRING(REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1, CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1)) -1))
        -- , [Entity Text]                  = NULL --RIGHT([Entity Text], CHARINDEX(',', REVERSE([Entity Text])) - 1)
        -- from EDW_PREPROD.dbo.OFAC_Reconciliation_All
        -- where [Unique Customer Id] not like '%"'
        -- and [Assigned user] not like '%"'
        -- and [sub-case id] not like '%"'
        -- and [sub-case status] not like '%"'
        -- and [Input Record status ] like '%"'; -- Terminating "

        --------------------------------------------------------------------------------
        -- Five Commas
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 1 ("51072461")
        --------------------------------------------------------------------------------
        -- select [Filename], [Case Id], [Dataset Name ], [Match Id],
        update EDW_PREPROD.dbo.OFAC_Reconciliation_All set 
          [Unique Customer ID] = [Unique Customer ID] + ',' + [Assigned User] + ',' + [Sub-case ID] + ',' + [Sub-case Status] + ',' + [Input Record Status ] + ',' + [Screening Expiration Date]
        , [Assigned User] = [Match Status]
        , [Sub-case ID] = [Match Type]
        , [Sub-case Status] = [Last Updated By]
        , [Input Record Status ] = [Last Updated Date]
        , [Screening Expiration Date] = [Risk Score]
        , [Match Status] = [Entity Id]
        , [Match Type] = [Initial Input Record Version]
        , [Last Updated By] = [Current Input Record Version]
        , [Last Updated Date] = [Record Sample]
        , [Risk Score] = [Stop Descriptor]
        , [Entity Id]                    = SUBSTRING([Entity Text], 0, CHARINDEX(',', [Entity Text]))
        , [Initial Input Record Version] = LEFT(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text]) + 1, LEN([Entity Text])),CHARINDEX(',', SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text]) + 1, LEN([Entity Text]))) - 1)
        , [Current Input Record Version] = LEFT(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1, LEN([Entity Text])), CHARINDEX(',', SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1, LEN([Entity Text]))) - 1)
        , [Record Sample]                = REVERSE(SUBSTRING(REVERSE(SUBSTRING([Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text], CHARINDEX(',', [Entity Text]) + 1) + 1) + 1, LEN([Entity Text]))), CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1, LEN([Entity Text])))
        , [Stop Descriptor]              = REVERSE(LEFT(SUBSTRING(REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1, CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1), CHARINDEX(',', SUBSTRING(REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1, CHARINDEX(',', REVERSE([Entity Text]), CHARINDEX(',', REVERSE([Entity Text])) + 1) + 1)) -1))
        , [Entity Text]                  = RIGHT([Entity Text], CHARINDEX(',', REVERSE([Entity Text])) - 1)
        from EDW_PREPROD.dbo.OFAC_Reconciliation_All
        where [Unique Customer Id]
        not like '%"'
            and [Assigned user] not like '%"'
            and [sub-case id] not like '%"'
            and [sub-case status] not like '%"'
            and [Input Record Status ] not like '%"';
        -- and [Screening Expiration Date] like '%"' -- Terminating "

        --------------------------------------------------------------------------------
        -- Remove Dupes
        --------------------------------------------------------------------------------
        -- 2022-09-01 ststeedman Commented out code to see what comes up in the checks...
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: ??? Runtime: ???
        --------------------------------------------------------------------------------
        -- WITH cte AS (
        --   SELECT ROW_NUMBER() OVER (PARTITION BY [Unique Customer Id], [Input Record Status ] ORDER BY [Current Input Record Version] DESC) AS rn
        --   FROM EDW_PREPROD.dbo.OFAC_Reconciliation_All
        --   WHERE [Input Record Status ] in ('"A"', '"I"')
        -- )
        -- DELETE FROM cte
        -- WHERE rn > 1;

        --------------------------------------------------------------------------------
        -- Remove ", format dates, clear unnecessary (dirty) fields
        --------------------------------------------------------------------------------
        -- 2022-08-30 ststeedman Rows: 4,700,065 Runtime: 00:01:43
        --------------------------------------------------------------------------------
        -- SELECT top 10
        UPDATE EDW_PREPROD.dbo.OFAC_Reconciliation_All SET 
          [Case Id]                      = REPLACE([Case Id], '"', ''),
          [Unique Customer Id]           = REPLACE([Unique Customer Id], '"', ''),
          [Input Record Status ]         = REPLACE([Input Record Status ], '"', ''),
          [Initial Input Record Version] = SUBSTRING([Initial Input Record Version], 8, 4) + '-'
                                        + SUBSTRING([Initial Input Record Version], 2, 2) + '-' 
                                        + SUBSTRING([Initial Input Record Version], 5, 2) + ' '
                                        + SUBSTRING([Initial Input Record Version], 13, 8),
          [Current Input Record Version] = SUBSTRING([Current Input Record Version], 8, 4) + '-'
                                        + SUBSTRING([Current Input Record Version], 2, 2) + '-'
                                        + SUBSTRING([Current Input Record Version], 5, 2) + ' '
                                        + SUBSTRING([Current Input Record Version], 13, 8),
          [Record Sample]                = NULL,
          [Stop Descriptor]              = NULL,
          [Entity Text]                  = NULL
        FROM EDW_PREPROD.dbo.OFAC_Reconciliation_All;

      -- Gather info for etl_controller
      SET @vn_rows_processed = ROWCOUNT_BIG();
      SET @vn_last_processed_event_id = SCOPE_IDENTITY();
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
      SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);

      SELECT @vdt_data_datetime = ( SELECT sql_date
        FROM ETL.dbo.day
        WHERE    today = 1
                                      );

      -- Update etl_controller
      EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                  @pn_rows_processed = @vn_rows_processed,
                  @pdt_data_datetime = @vdt_data_datetime,
                  @pdt_process_start_datetime = @vdt_process_start_datetime,
                  @pdt_process_end_datetime = @vdt_process_end_datetime,
                  @pn_error_number = @vn_error, @ps_comment = NULL,
                  @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION

  END TRY

  BEGIN CATCH

    IF @@TRANCOUNT > 0
      ROLLBACK TRANSACTION;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message = 'Error: Loading destination_table_name between '
                + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                @pn_rows_processed = @vn_rows_processed,
                @pdt_process_start_datetime = @vdt_process_start_datetime,
                @pdt_data_datetime = @vdt_data_datetime,
                @pdt_process_end_datetime = @vdt_process_end_datetime,
                @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
                @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name, @user_message = @vs_user_message,
                @status = 0, @remedy = 'Contact EDW team'

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

  END CATCH	

END;