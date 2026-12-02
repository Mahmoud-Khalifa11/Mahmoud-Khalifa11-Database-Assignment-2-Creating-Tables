# Mahmoud-Khalifa11-Database-Assignment-2-Creating-Tables

Assignment repo for assignment/1-12 (Database Assignment 2 : Creating Tables)

// LeetCode 238
// 5.1 - Solution with a prefix[] and a suffix[] array
// prefix[i] = product of everything to the LEFT of i
// suffix[i] = product of everything to the RIGHT of i
// answer[i] = prefix[i] \* suffix[i]
// Time complexity: O(n)
// Space complexity: O(n) (the two extra arrays prefix[] and suffix[];)

public class Solution
{
public int[] ProductExceptSelf(int[] nums)
{
int n = nums.Length;
int[] prefix = new int[n];
int[] suffix = new int[n];
int[] answer = new int[n];

        prefix[0] = 1;
        for (int i = 1; i < n; i++)
            prefix[i] = prefix[i - 1] * nums[i - 1];

        suffix[n - 1] = 1;
        for (int i = n - 2; i >= 0; i--)
            suffix[i] = suffix[i + 1] * nums[i + 1];

        for (int i = 0; i < n; i++)
            answer[i] = prefix[i] * suffix[i];

        return answer;
    }

    // 5.2 - Follow-up: O(1)
    // Time complexity: O(n)
    // Space complexity: O(1)
    public int[] ProductExceptSelfConstantSpace(int[] nums)
    {
        int n = nums.Length;
        int[] answer = new int[n];

        answer[0] = 1;
        for (int i = 1; i < n; i++)
            answer[i] = answer[i - 1] * nums[i - 1];

        int suffix = 1;
        for (int i = n - 1; i >= 0; i--)
        {
            answer[i] *= suffix;
            suffix *= nums[i];
        }

        return answer;
    }

}
