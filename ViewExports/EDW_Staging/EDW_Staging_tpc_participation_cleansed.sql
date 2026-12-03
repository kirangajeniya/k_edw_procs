


CREATE VIEW tpc.participation_cleansed
AS

SELECT part.[participation_key]
      ,part.[process_period_key]
      ,part.[participant_key]
      ,part.[policy_key]
      ,part.[participation_percent]/aggPart.[participation_percent] [participation_percent]
  FROM [tpc].[participation] part
JOIN
(
	SELECT [process_period_key]
		  ,[policy_key]
		  ,SUM([participation_percent]) [participation_percent]
	  FROM [EDW_Staging].[tpc].[participation]
	GROUP BY [process_period_key]
		  ,[policy_key]
) aggPart ON aggPart.process_period_key = part.process_period_key
			AND aggPart.policy_key = part.policy_key
