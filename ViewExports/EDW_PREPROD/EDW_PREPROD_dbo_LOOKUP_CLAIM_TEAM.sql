

CREATE VIEW [dbo].[LOOKUP_CLAIM_TEAM] 
AS

SELECT
    CONVERT(VARCHAR(255), [Name] COLLATE Latin1_General_CI_AI) [Claim Handler Name],
    CONVERT(VARCHAR(255), [Claim Team_Name] COLLATE SQL_Latin1_General_CP1_CI_AS) [Claim Team],
    CONVERT(VARCHAR(20), [Region_Name] COLLATE Latin1_General_CI_AI) [REGION],
    CONVERT(VARCHAR(30), [Claim Area Handled_Name] COLLATE Latin1_General_CI_AI) [AreaHandled] ,
    [Email],
    [Third Party Administrator_Name] COLLATE Latin1_General_CI_AI [Third Party Administrator_Name],
    [Supervisor_Name] COLLATE Latin1_General_CI_AI [Supervisor]
FROM [MDS].[mdm].[Claim_Handler]



