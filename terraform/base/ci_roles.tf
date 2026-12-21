# Roles used by the Terraform GitHub Actions workflow.
#  - tf-plan : read-only, assumed by pull requests, can only read base/* state
#  - tf-apply: admin, assumed only by jobs that use the GitHub environment "terraform-apply"

variable "github_sub_prefix" {
  type        = string
  description = "OIDC subject prefix GitHub sends for this repo (includes owner and repo IDs)"
  default     = "repo:A-d-i-t-y@167619811/complaints@1500314072"
}

locals {
  state_bucket = "hostel-tfstate-${data.aws_caller_identity.current.account_id}"
}

# ---------- plan role (pull requests) ----------
data "aws_iam_policy_document" "tf_plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_sub_prefix}:pull_request"]
    }
  }
}

resource "aws_iam_role" "tf_plan" {
  name               = "${var.project}-tf-plan"
  assume_role_policy = data.aws_iam_policy_document.tf_plan_trust.json
}

resource "aws_iam_role_policy_attachment" "tf_plan_readonly" {
  role       = aws_iam_role.tf_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Read only the base stack state (the app state holds the database password)
data "aws_iam_policy_document" "tf_plan_state" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::${local.state_bucket}"]
  }

  statement {
    actions   = ["s3:GetObject"]
    resources = ["arn:aws:s3:::${local.state_bucket}/base/*"]
  }
}

resource "aws_iam_role_policy" "tf_plan_state" {
  name   = "read-base-state"
  role   = aws_iam_role.tf_plan.id
  policy = data.aws_iam_policy_document.tf_plan_state.json
}

# ---------- apply role (protected environment) ----------
data "aws_iam_policy_document" "tf_apply_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_sub_prefix}:environment:terraform-apply"]
    }
  }
}

resource "aws_iam_role" "tf_apply" {
  name               = "${var.project}-tf-apply"
  assume_role_policy = data.aws_iam_policy_document.tf_apply_trust.json
}

# Lab shortcut: the base stack creates IAM roles, VPC and ECR, so apply needs wide access.
# Tighten this later; for now the trust policy above is the guard.
resource "aws_iam_role_policy_attachment" "tf_apply_admin" {
  role       = aws_iam_role.tf_apply.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

output "tf_plan_role_arn" {
  value = aws_iam_role.tf_plan.arn
}

output "tf_apply_role_arn" {
  value = aws_iam_role.tf_apply.arn
}
