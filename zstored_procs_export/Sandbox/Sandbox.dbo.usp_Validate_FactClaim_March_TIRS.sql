-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Validate_FactClaim_March_TIRS


--exec [dbo].[usp_Validate_FactClaim_JULY_TIRS] 'Checks_TIRS_' ,0
CREATE       PROCEDURE [dbo].[usp_Validate_FactClaim_March_TIRS]
    @ProcessDescription VARCHAR(255) = NULL,
    @ForceDelete BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (   SELECT 1
                        FROM INFORMATION_SCHEMA.TABLES
                       WHERE TABLE_NAME = 'FactClaim_Validation_Log')
    BEGIN
        CREATE TABLE dbo.[FactClaim_Validation_Log] (
            ValidationID INT IDENTITY(1, 1) PRIMARY KEY,
            MeasureCode NVARCHAR(128) NOT NULL,
            SourceTotal MONEY NULL,
            TargetTotal MONEY NULL,
            AbsoluteDifference MONEY NULL,
            RelativeDifferencePercent DECIMAL(18, 6) NULL,
            ValidationStatus BIT NULL,
            ProcessDescription VARCHAR(255) NULL,
            LogDate DATETIME
                DEFAULT GETDATE());
    END;
    declare @TodayDate date = cast(getdate() as date)
    delete from dbo.[FactClaim_Validation_Log]
     WHERE 1                     = @ForceDelete
       AND CAST(LogDate AS DATE) = @TodayDate;

    DECLARE @Measures TABLE (
        MeasureCode NVARCHAR(128),
        MeasureCodeUSD NVARCHAR(128));
    INSERT INTO @Measures (MeasureCode,
                           MeasureCodeUSD)
    SELECT DISTINCT LTRIM(RTRIM(MeasureCode)),
           CASE
                WHEN MeasureCode
				--NOT IN 
				--( 'SUMMABLE_UEPR_RPT_CURR1', 'SUMMABLE_UEPR_RPT_CURR2',
    --                                      'SUMMABLE_DAC_RPT_CURR1', 'SUMMABLE_DAC_RPT_CURR2',
    --                                      'SUMMABLE_FUNDS_RELEASED_LOSSES' )
										    not like '%FIRV%' 
										  THEN LTRIM(RTRIM(MeasureCode)) + '_USD' END
      FROM [EDW_PREPROD].assumed.DimMeasure
     WHERE Entity = 'Claim'
       AND MeasureCode not like '%FIRV%';
    DECLARE @Measure    NVARCHAR(128),
            @MeasureUSD NVARCHAR(128);
    DECLARE MeasureCursor CURSOR FOR
    SELECT MeasureCode,
           MeasureCodeUSD
      FROM @Measures;
    OPEN MeasureCursor;
    FETCH NEXT FROM MeasureCursor
     INTO @Measure,
          @MeasureUSD;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @SQL NVARCHAR(MAX);
        SET @SQL
            = '
        INSERT INTO [dbo].[FactClaim_Validation_Log] (MeasureCode, SourceTotal, LogDate, ProcessDescription)
        SELECT ''' + @Measure + ''', ISNULL(SUM([' + @Measure 
								  
              + ']), 0), GETDATE() , @ProcessDescription
        FROM [EDW_PREPROD].dbo.RS_TIRS_CLAIMS
		Where reg_date=''2025-03-01''
		and Source=''TIRS''';

        EXEC sp_executesql @SQL, N'@ProcessDescription VARCHAR(255)', @ProcessDescription;
        SET @SQL
            = '
          UPDATE [dbo].[FactClaim_Validation_Log]
		SET TargetTotal = (
        SELECT ISNULL(SUM([' + @Measure + ']), 0)
        FROM [EDW_PREPROD].dbo.V_RS_TIRS_CLAIMS
        WHERE reg_date = ''2025-03-01''
          AND Source = ''TIRS''
    )
        WHERE MeasureCode = ''' + @Measure + '''
			   AND ProcessDescription = @ProcessDescription
               AND CAST(LogDate AS DATE) = @TodayDate;'
            EXEC sp_executesql @SQL, 
                  N'@ProcessDescription VARCHAR(255), @TodayDate DATE', 
                  @ProcessDescription, @TodayDate;
        IF @MeasureUSD IS NOT NULL
        BEGIN
            SET @SQL
                = '
            INSERT INTO [dbo].[FactClaim_Validation_Log] (MeasureCode, SourceTotal, LogDate, ProcessDescription)
            SELECT ''' + @MeasureUSD + ''', ISNULL(SUM([' + @MeasureUSD
                  + ']), 0), GETDATE(), @ProcessDescription
            FROM [EDW_PREPROD].dbo.RS_TIRS_CLAIMS
			Where reg_date=''2025-03-01''
			and Source=''TIRS''';
            EXEC sp_executesql @SQL, N'@ProcessDescription VARCHAR(255)', @ProcessDescription;
									
            SET @SQL
                = '
            UPDATE [dbo].[FactClaim_Validation_Log]
        SET TargetTotal = (
            SELECT ISNULL(SUM([' + @MeasureUSD + ']), 0)
            FROM [EDW_PREPROD].dbo.V_RS_TIRS_CLAIMS
            WHERE reg_date = ''2025-03-01''
              AND Source = ''TIRS''
			  )

       WHERE MeasureCode = ''' + @MeasureUSD + '''
			   AND ProcessDescription = @ProcessDescription
               AND CAST(LogDate AS DATE) = @TodayDate;'
            EXEC sp_executesql @SQL, 
                  N'@ProcessDescription VARCHAR(255), @TodayDate DATE', 
                  @ProcessDescription, @TodayDate;
        END;
        FETCH NEXT FROM MeasureCursor
         INTO @Measure,
              @MeasureUSD;
    END;
    CLOSE MeasureCursor;
    DEALLOCATE MeasureCursor;
    UPDATE [dbo].[FactClaim_Validation_Log]
       SET 
           SourceTotal = ISNULL(SourceTotal, 0),
           TargetTotal = ISNULL(TargetTotal, 0),
           AbsoluteDifference = ABS(SourceTotal - TargetTotal),
           RelativeDifferencePercent = CASE
                                            WHEN SourceTotal = 0 THEN (CASE
                                                                            WHEN TargetTotal = 0 THEN 0
                                                                            ELSE NULL END)
                                            ELSE (ABS(SourceTotal - TargetTotal) / ABS(SourceTotal) * 100) END,
           ValidationStatus = CASE
                                   WHEN SourceTotal = 0
                                    AND TargetTotal = 0 THEN 1
                                   ELSE
                                       CASE
                                            WHEN ABS(TargetTotal - SourceTotal) / NULLIF(ABS(SourceTotal), 0) <= 0.005 THEN
                                                1
                                            ELSE 0 END END
											
			where	ProcessDescription =@ProcessDescription	
			        AND CAST(LogDate AS DATE) = @TodayDate
END;
