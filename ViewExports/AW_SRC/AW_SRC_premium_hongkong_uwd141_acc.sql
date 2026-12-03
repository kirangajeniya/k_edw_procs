
--SELECT TOP 10 * FROM premium_hongkong.uwd141_acc

CREATE VIEW premium_hongkong.uwd141_acc
AS

/*****************************************************************************
**		Name:	premium_hongkong.uwd141_acc.sql
**		Desc:	This script creates the premium_hongkong.uwd141_acc view.
**          This view contains uwd141 data from 2013 onwards and is used by
**          the accumulation procs.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**    07/05/2016  Robert Mc Gonigle  Initial version.
**                                   AccuRev 2512. INC0296568, CCB #7146.
******************************************************************************/
SELECT u141.bptr
      ,u141.endcnt
      ,u141.fptr
      ,u141.policy
      ,u141.rencnt
      ,u141.riskgp
      ,u141.riskno
      ,u141.prov_n
      ,u141.dist_n
      ,u141.blok_n
      ,u141.sisub
      ,u141.effdat
      ,u141.rowid
  FROM [AW_SRC].[premium_hongkong].[uwm100_delta] u100 (NOLOCK)
  JOIN [AW_SRC].[premium_hongkong].[uwd141] u141 (NOLOCK)
  ON u100.policy = u141.policy
  AND u100.rencnt = u141.rencnt
  AND u100.endcnt = u141.endcnt
  WHERE u100.archived = 0
  AND u100.trndat >= '2013-01-01'
  AND ISNULL(u141.deleted_flag, 0) != 1

