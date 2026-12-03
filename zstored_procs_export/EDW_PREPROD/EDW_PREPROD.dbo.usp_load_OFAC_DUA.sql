-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_OFAC_DUA


CREATE PROCEDURE dbo.usp_load_OFAC_DUA
AS /*****************************************************************************
	**		Name:	dbo.usp_load_OFAC_DUA
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.OFAC_DUA.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/01/2016	Tom Q			Initial version.
	**                                  
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
	
    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
	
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

        

        IF OBJECT_ID('tempdb..#ofac_dua_temp') IS NOT NULL
            DROP TABLE #ofac_dua_temp;



        SELECT  ID ,
                InsuredName ,
                Country ,
                Source ,
                SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(ISNULL(ID,
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([InsuredName],
                                                              0) AS VARCHAR(10))
                                                              + CAST(ISNULL([Country],
                                                              0) AS VARCHAR(10)) 
															  --+ CAST(ISNULL([Source], 0) AS VARCHAR(10)) 															  
                                                              ))), 3, 32) AS HashValue
        INTO    #ofac_dua_temp
        FROM    ( SELECT DISTINCT
                            MIN(Id) AS ID ,
                            [Insured] InsuredName ,
                            'United Kingdom' AS Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].[GravityPolicyPremium] risk
                            INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
				  WHERE		risk.[Expiry Date] >= GETDATE()
                  GROUP BY  risk.Insured ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(Id) AS ID ,
                            [Insured] ,
                            'United Kingdom' AS Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].GravityTerrorismPremium risk
                            INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
				  WHERE		risk.[Expiry Date] >= GETDATE()
                  GROUP BY  risk.Insured ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(Id) AS ID ,
                            FullNameOrCompanyName ,
                            'United Kingdom' AS Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].GravityClaims risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  WHERE		risk.[ClaimStatus] NOT IN ('Closed','Finalised')
                  GROUP BY  risk.FullNameOrCompanyName ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.LossLocation) AS Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].InternationalClaims risk
                  JOIN		[EDW_PREPROD].[aorta].v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.LossLocation
				  WHERE		risk.[ClaimStatus] NOT IN ('Closed','Finalised')
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.LossLocation) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(Id) AS ID ,
                            InsuredName ,
                            '' AS Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].InternationalPolicyPremium risk
                            INNER JOIN EDW_PREPROD.aorta.v_Feedrange feed ON feed.FeedInternalId = risk.FeedInternalId
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) Country ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].[InternationalRiskCasualty] risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) Country,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].InternationalRiskDirectorsAndOfficers risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions] risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].[InternationalRiskMarine] risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
				  WHERE		risk.[ExipryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].[InternationalRiskProperty] risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.InsuredDomicile
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[InsuredDomicile]) ,
                            'AORTA-' + feed.FeedTypeName
                  UNION ALL
                  SELECT DISTINCT
                            MIN(risk.[Id]) AS ID ,
                            InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[LocationCountry]) ,
                            'AORTA-' + feed.FeedTypeName Source
                  FROM      [EDW_PREPROD].[aorta].InternationalRiskSmallMediumEnterprises risk
                  JOIN		[EDW_PREPROD].[aorta].[v_Feedrange] feed ON feed.FeedInternalId = risk.FeedInternalId
				  LEFT JOIN	[MDS].[mdm].[Country] cnt ON cnt.[ISO Alpha-2 Code] COLLATE Latin1_General_CI_AI = risk.[LocationCountry]
				  WHERE		risk.[ExpiryDate] >= GETDATE()
                  GROUP BY  risk.InsuredName ,
                            ISNULL(cnt.[Name] COLLATE Latin1_General_CI_AI, risk.[LocationCountry]) ,
                            'AORTA-' + feed.FeedTypeName
                ) x;



        INSERT  INTO EDW_PREPROD.dbo.OFAC_DUA
                ( Id ,
                  InsuredName ,
                  Country ,
                  Source ,
                  HashValue
                )
                SELECT  Id ,
                        InsuredName ,
                        Country ,
                        Source ,
                        HashValue
                FROM    (
       MERGE EDW_PREPROD.dbo.OFAC_DUA t
       USING #ofac_dua_temp s
       ON t.Id = s.ID 
		AND t.Source = s.Source COLLATE DATABASE_DEFAULT
       WHEN NOT MATCHED THEN
        INSERT ( Id ,
                 InsuredName ,
                 Country ,
                 Source ,
                 HashValue
               )
        VALUES ( s.ID ,
                 s.InsuredName ,
                 s.Country ,
                 s.Source ,
                 s.HashValue
               )
       WHEN MATCHED 
		AND t.HashValue <> s.HashValue COLLATE DATABASE_DEFAULT
        AND t.IsCurrent = 1 THEN
        UPDATE SET
               t.ModifyDateTime = GETDATE() ,
               t.IsCurrent = 0,
			   t.IsActive = 1
		WHEN NOT MATCHED BY SOURCE
			AND t.IsCurrent = 1
			AND t.IsActive = 1
			THEN
				UPDATE
				SET t.ModifyDateTime = GETDATE(),
					t.IsActive = 0
       OUTPUT
        $Action Action_Out ,
        s.ID ,
        s.InsuredName ,
        s.Country ,
        s.Source ,
        s.HashValue
) AS MERGE_OUT
        WHERE   MERGE_OUT.Action_Out = 'UPDATE'
		AND NOT MERGE_OUT.[ID] IS NULL;



						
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

