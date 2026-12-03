
CREATE VIEW dbo.vw_LegalEntityMap
AS
    SELECT  lge.LegalEntityID ,
            CASE WHEN CodeValue = 'AWRE'
                 THEN ISNULL(awic.LegalEntityID, lge.LegalEntityID)
                 WHEN CodeValue = 'NUIC'
                 THEN ISNULL(awnac.LegalEntityID, lge.LegalEntityID)
                 WHEN CodeValue = 'DSI'
                 THEN ISNULL(awslic.LegalEntityID, lge.LegalEntityID)
                 WHEN CodeValue = 'DNA'
                 THEN ISNULL(awsic.LegalEntityID, lge.LegalEntityID)
                 ELSE lge.LegalEntityID
            END AS MapsToLegalEntityID ,
            GUID ,
            CodeValue ,
            Description ,
            SourceID ,
            Active ,
            EntryDate ,
            UpdateDate ,
            ETLLoadID
    FROM    [DM_DataStandard].[dbo].[LegalEntity] lge
            LEFT OUTER JOIN ( SELECT    LegalEntityID
                              FROM      [DM_DataStandard].[dbo].[LegalEntity]
                              WHERE     CodeValue = 'AWIC'
                            ) awic ON 1 = 1
            LEFT OUTER JOIN ( SELECT    LegalEntityID
                              FROM      [DM_DataStandard].[dbo].[LegalEntity]
                              WHERE     CodeValue = 'AWNAC'
                            ) awnac ON 1 = 1
            LEFT OUTER JOIN ( SELECT    LegalEntityID
                              FROM      [DM_DataStandard].[dbo].[LegalEntity]
                              WHERE     CodeValue = 'AWSLIC'
                            ) awslic ON 1 = 1
            LEFT OUTER JOIN ( SELECT    LegalEntityID
                              FROM      [DM_DataStandard].[dbo].[LegalEntity]
                              WHERE     CodeValue = 'AWSIC'
                            ) awsic ON 1 = 1;

