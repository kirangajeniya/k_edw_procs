
--SELECT TOP 10 * FROM premium_hongkong.uwd132_acc


CREATE VIEW premium_hongkong.uwd132_acc
AS

/*****************************************************************************
**		Name:	premium_hongkong.uwd132_acc.sql
**		Desc:	This script creates the premium_hongkong.uwd132_acc view.
**          This view contains uwd132 data from 2013 onwards and is used by
**          the accumulation procs.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**    07/05/2016  Robert Mc Gonigle  Initial version.
**                                   AccuRev 2512. INC0296568, CCB #7146.
******************************************************************************/
SELECT u132.bencod
      ,u132.rate
      ,u132.gap_ae
      ,u132.gap_c
      ,u132.dl1_c
      ,u132.dl2_c
      ,u132.dl3_c
      ,u132.pd_aep
      ,u132.prem_c
      ,u132.fptr
      ,u132.bptr
      ,u132.policy
      ,u132.rencnt
      ,u132.endcnt
      ,u132.riskgp
      ,u132.riskno
      ,u132.itemno
      ,u132.benvar
      ,u132.rateae
      ,u132.rowid
  FROM [AW_SRC].[premium_hongkong].[uwm100_delta] u100 (NOLOCK)
  JOIN [AW_SRC].[premium_hongkong].[uwd132] u132 (NOLOCK)
  ON u100.policy = u132.policy
  AND u100.rencnt = u132.rencnt
  AND u100.endcnt = u132.endcnt
  WHERE u100.archived  = 0
  AND u100.trndat >= '2013-01-01'
  AND ISNULL(u132.deleted_flag, 0) != 1

